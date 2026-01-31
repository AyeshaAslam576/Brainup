import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Custom Cupertino-style page route with smooth slide + fade transition
class CupertinoSlideFadeRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  @override
  final bool fullscreenDialog; // ignore: overridden_fields

  CupertinoSlideFadeRoute({
    required this.page,
    this.fullscreenDialog = false,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: const Duration(milliseconds: 450),
          reverseTransitionDuration: const Duration(milliseconds: 400),
          fullscreenDialog: fullscreenDialog,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            // Smooth slide animation (from right to left)
            final slideAnimation = Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              ),
            );

            // Smooth fade animation
            final fadeAnimation = Tween<double>(
              begin: 0.0,
              end: 1.0,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
                reverseCurve: const Interval(0.0, 0.5, curve: Curves.easeIn),
              ),
            );

            // Subtle background fade for previous page
            final secondaryFadeAnimation = Tween<double>(
              begin: 1.0,
              end: 0.96,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
            );

            // Scale animation for premium feel
            final scaleAnimation = Tween<double>(
              begin: 0.98,
              end: 1.0,
            ).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              ),
            );

            return FadeTransition(
              opacity: fadeAnimation,
              child: SlideTransition(
                position: slideAnimation,
                child: ScaleTransition(
                  scale: scaleAnimation,
                  child: FadeTransition(
                    opacity: secondaryFadeAnimation,
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
}

/// Helper to navigate with custom transition
extension NavigationExtension on BuildContext {
  Future<T?> pushWithTransition<T>(
    Widget page, {
    bool fullscreenDialog = false,
  }) {
    return Navigator.of(this).push<T>(
      CupertinoSlideFadeRoute(
        page: page,
        fullscreenDialog: fullscreenDialog,
      ),
    );
  }

  Future<T?> pushReplacementWithTransition<T>(
    Widget page, {
    bool fullscreenDialog = false,
  }) {
    return Navigator.of(this).pushReplacement<T, void>(
      CupertinoSlideFadeRoute(
        page: page,
        fullscreenDialog: fullscreenDialog,
      ),
    );
  }
}


