import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Card with soft lift effect on appearance
class AnimatedCard extends StatefulWidget {
  final Widget child;
  final int index;
  final AnimationController controller;
  final Duration delay;
  final double liftAmount;

  const AnimatedCard({
    super.key,
    required this.child,
    required this.index,
    required this.controller,
    this.delay = const Duration(milliseconds: 50),
    this.liftAmount = 20.0,
  });

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard> {
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    final delayMs = widget.index * widget.delay.inMilliseconds;
    final startDelay = delayMs / widget.controller.duration!.inMilliseconds;
    final duration = 0.6;

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: widget.controller,
        curve: Interval(
          startDelay,
          startDelay + duration,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: widget.controller,
        curve: Interval(
          startDelay,
          startDelay + duration,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: Offset(0, widget.liftAmount / 100),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: widget.controller,
        curve: Interval(
          startDelay,
          startDelay + duration,
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: widget.child,
        ),
      ),
    );
  }
}

