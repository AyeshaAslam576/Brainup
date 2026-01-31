import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'haptic_feedback.dart';

/// Animation helper class for consistent animations across the app
class AppAnimations {
  // Animation Durations
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 600);
  static const Duration verySlow = Duration(milliseconds: 1200);
  
  // Animation Curves
  static const Curve defaultCurve = Curves.easeOut;
  static const Curve bounceCurve = Curves.easeOutCubic;
  static const Curve smoothCurve = Curves.easeInOutCubic;
  
  /// Creates a fade animation
  static Animation<double> createFadeAnimation(
    AnimationController controller, {
    double begin = 0.0,
    double end = 1.0,
    Curve curve = defaultCurve,
    Interval? interval,
  }) {
    final animation = Tween<double>(begin: begin, end: end).animate(
      interval != null
          ? CurvedAnimation(parent: controller, curve: interval)
          : CurvedAnimation(parent: controller, curve: curve),
    );
    return animation;
  }
  
  /// Creates a slide animation
  static Animation<Offset> createSlideAnimation(
    AnimationController controller, {
    Offset begin = const Offset(0, 0.3),
    Offset end = Offset.zero,
    Curve curve = defaultCurve,
    Interval? interval,
  }) {
    final animation = Tween<Offset>(begin: begin, end: end).animate(
      interval != null
          ? CurvedAnimation(parent: controller, curve: interval)
          : CurvedAnimation(parent: controller, curve: curve),
    );
    return animation;
  }
  
  /// Creates a scale animation
  static Animation<double> createScaleAnimation(
    AnimationController controller, {
    double begin = 0.85,
    double end = 1.0,
    Curve curve = defaultCurve,
    Interval? interval,
  }) {
    final animation = Tween<double>(begin: begin, end: end).animate(
      interval != null
          ? CurvedAnimation(parent: controller, curve: interval)
          : CurvedAnimation(parent: controller, curve: curve),
    );
    return animation;
  }
  
  /// Creates staggered animations for a list of items
  static List<Animation<double>> createStaggeredAnimations(
    AnimationController controller,
    int count, {
    double startDelay = 0.0,
    double delayIncrement = 0.1,
    double duration = 0.5,
    Curve curve = defaultCurve,
  }) {
    return List.generate(
      count,
      (index) => Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: Interval(
            startDelay + (index * delayIncrement),
            startDelay + duration + (index * delayIncrement),
            curve: curve,
          ),
        ),
      ),
    );
  }
}

/// Fade transition widget
class FadeTransitionWidget extends StatelessWidget {
  final Widget child;
  final Animation<double> animation;

  const FadeTransitionWidget({
    super.key,
    required this.child,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: child,
    );
  }
}

/// Slide transition widget
class SlideTransitionWidget extends StatelessWidget {
  final Widget child;
  final Animation<Offset> animation;

  const SlideTransitionWidget({
    super.key,
    required this.child,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: animation,
      child: child,
    );
  }
}

/// Scale transition widget
class ScaleTransitionWidget extends StatelessWidget {
  final Widget child;
  final Animation<double> animation;

  const ScaleTransitionWidget({
    super.key,
    required this.child,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: animation,
      child: child,
    );
  }
}

/// Combined fade and slide transition
class FadeSlideTransitionWidget extends StatelessWidget {
  final Widget child;
  final Animation<double> fadeAnimation;
  final Animation<Offset> slideAnimation;

  const FadeSlideTransitionWidget({
    super.key,
    required this.child,
    required this.fadeAnimation,
    required this.slideAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: child,
      ),
    );
  }
}

/// Animated button with scale on tap
class AnimatedButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Duration duration;
  final double scaleValue;

  const AnimatedButton({
    super.key,
    required this.child,
    this.onTap,
    this.duration = AppAnimations.fast,
    this.scaleValue = 0.95,
  });

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.scaleValue,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.deferToChild,
      onTapDown: (_) {
        AppHaptics.lightImpact();
        _controller.forward();
      },
      onTapUp: (_) {
        _controller.reverse();
        // Schedule callback after frame to avoid mouse tracker issues
        WidgetsBinding.instance.addPostFrameCallback((_) {
          widget.onTap?.call();
        });
      },
      onTapCancel: () {
        _controller.reverse();
      },
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}

