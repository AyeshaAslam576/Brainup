// This file demonstrates how to use the global theme system
// It's not meant to be imported, just for reference

/*
// 1. Using Text Styles
Text(
  'Hello World',
  style: AppTheme.getDisplayLarge(context),
)

Text(
  'Subtitle',
  style: AppTheme.getBodyMedium(context),
)

// 2. Using Gradients
Container(
  decoration: AppTheme.getBackgroundGradient(context),
  child: YourWidget(),
)

// Or use the widget
GradientBackground(
  child: YourWidget(),
)

PrimaryGradientBackground(
  child: YourWidget(),
)

// 3. Using Glassmorphism Cards
GlassmorphismCard(
  padding: EdgeInsets.all(20),
  child: YourContent(),
)

// 4. Using Animations
// In your StatefulWidget with SingleTickerProviderStateMixin:
late AnimationController _controller;
late Animation<double> _fadeAnimation;
late Animation<Offset> _slideAnimation;

@override
void initState() {
  super.initState();
  _controller = AnimationController(
    duration: AppAnimations.normal,
    vsync: this,
  );
  
  _fadeAnimation = AppAnimations.createFadeAnimation(_controller);
  _slideAnimation = AppAnimations.createSlideAnimation(_controller);
  
  _controller.forward();
}

// Use in build:
FadeSlideTransitionWidget(
  fadeAnimation: _fadeAnimation,
  slideAnimation: _slideAnimation,
  child: YourWidget(),
)

// 5. Using Animated Button
AnimatedButton(
  onTap: () => print('Tapped'),
  child: Container(
    padding: EdgeInsets.all(16),
    child: Text('Tap Me'),
  ),
)

// 6. Using Staggered Animations
final animations = AppAnimations.createStaggeredAnimations(
  _controller,
  4, // number of items
  startDelay: 0.0,
  delayIncrement: 0.1,
);

// Then use:
FadeTransition(
  opacity: animations[0],
  child: FirstCard(),
)
*/







