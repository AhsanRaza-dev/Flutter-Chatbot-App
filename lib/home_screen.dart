import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'dart:math' as Math;

import 'package:task/model_list.dart';
import 'package:task/routes/routes.dart';

class GenAIHomeScreen extends StatefulWidget {
  const GenAIHomeScreen({super.key});

  @override
  State<GenAIHomeScreen> createState() => _GenAIHomeScreenState();
}

class _GenAIHomeScreenState extends State<GenAIHomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _backgroundController;
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _profileController;
  late Animation<double> _backgroundAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _profileScaleAnimation;

  @override
  void initState() {
    super.initState();

    _backgroundController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _profileController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    _backgroundAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(_backgroundController);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );

    _profileScaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _profileController, curve: Curves.easeInOut),
    );

    _fadeController.forward();
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
    _profileController.dispose();
    super.dispose();
  }

  void _onChatTap() {
    HapticFeedback.mediumImpact();
    _scaleController.forward().then((_) {
      _scaleController.reverse();
    });

    // Navigate to model selection screen using GetX
    Get.to(() => ModelListScreen());
  }

  void _onProfileTap() {
    HapticFeedback.lightImpact();
    _profileController.forward().then((_) {
      _profileController.reverse();
    });

    // Navigate to profile screen using GetX with named route
    Get.toNamed(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;

    // Device classification
    final isTablet = screenWidth > 600;
    final isLandscape = screenWidth > screenHeight;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _backgroundAnimation,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: [
                  0.0 + _backgroundAnimation.value * 0.1,
                  0.3 + _backgroundAnimation.value * 0.2,
                  0.7 + _backgroundAnimation.value * 0.1,
                  1.0,
                ],
                colors: [
                  Color.lerp(
                    const Color(0xFF6B73FF),
                    const Color(0xFF9B59B6),
                    _backgroundAnimation.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF9B59B6),
                    const Color(0xFF3742FA),
                    _backgroundAnimation.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF3742FA),
                    const Color(0xFF2F80ED),
                    _backgroundAnimation.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF2F80ED),
                    const Color(0xFF56CCF2),
                    _backgroundAnimation.value,
                  )!,
                ],
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  // Main content
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child:
                        isLandscape && !isTablet
                            ? _buildLandscapeLayout(context)
                            : _buildPortraitLayout(context),
                  ),
                  // Profile icon
                  _buildProfileIcon(context),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileIcon(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final isTablet = screenWidth > 600;

    double iconSize = isTablet ? 50.0 : (screenWidth < 360 ? 40.0 : 45.0);
    double marginTop = isTablet ? 20.0 : (screenWidth < 360 ? 10.0 : 15.0);
    double marginRight = isTablet ? 25.0 : (screenWidth < 360 ? 15.0 : 20.0);

    return Positioned(
      top: marginTop,
      right: marginRight,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _profileScaleAnimation,
          child: GestureDetector(
            onTap: _onProfileTap,
            child: Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.3),
                    Colors.white.withOpacity(0.1),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withOpacity(0.4),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(iconSize / 2),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                  ),
                  child: Icon(
                    Icons.person,
                    size: iconSize * 0.6,
                    color: Colors.white,
                  ),
                  // Uncomment below and replace with actual image when you have user image
                  /*
                  child: Image.network(
                    'https://your-user-image-url.com/image.jpg', // Replace with actual user image URL
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.person,
                        size: iconSize * 0.6,
                        color: Colors.white,
                      );
                    },
                  ),
                  */
                  // Or use Image.asset for local images:
                  /*
                  child: Image.asset(
                    'assets/images/profile_picture.jpg', // Replace with your asset path
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.person,
                        size: iconSize * 0.6,
                        color: Colors.white,
                      );
                    },
                  ),
                  */
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitLayout(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;
    final isTablet = screenWidth > 600;
    final isShortScreen = screenHeight < 650;

    return Column(
      children: [
        // Header with animated particles
        Expanded(
          flex: isShortScreen ? 1 : (isTablet ? 3 : 2),
          child: Stack(
            children: [
              // Animated particles
              ...List.generate(
                isTablet ? 25 : (screenWidth < 360 ? 15 : 20),
                (index) =>
                    _buildFloatingParticle(index, screenWidth, screenHeight),
              ),
              // Main content
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Animated logo
                      _buildAnimatedLogo(screenWidth, screenHeight, isTablet),
                      SizedBox(
                        height: _getResponsiveHeight(screenHeight, 30, 40, 50),
                      ),

                      // Title with gradient text
                      ShaderMask(
                        shaderCallback:
                            (bounds) => const LinearGradient(
                              colors: [Colors.white, Color(0xFFE8F4FD)],
                            ).createShader(bounds),
                        child: Text(
                          'Personal Assistant AI',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: _getResponsiveFontSize(
                              screenWidth,
                              screenHeight,
                              28,
                              30,
                              48,
                            ),
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(
                        height: _getResponsiveHeight(screenHeight, 8, 12, 16),
                      ),

                      // Subtitle
                      Text(
                        'Jarvis for your daily tasks',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: _getResponsiveFontSize(
                            screenWidth,
                            screenHeight,
                            14,
                            12,
                            24,
                          ),
                          color: Colors.white.withOpacity(0.6),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Main action section
        Expanded(
          flex: isShortScreen ? 2 : 3,
          child: Padding(
            padding: EdgeInsets.all(
              _getResponsivePadding(screenWidth, 20, 24, 32),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Main chat button
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildMainChatButton(context),
                ),
                SizedBox(
                  height: _getResponsiveHeight(screenHeight, 30, 40, 60),
                ),

                // Feature cards
                _buildFeatureCards(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLandscapeLayout(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;

    return Row(
      children: [
        // Left side - Header
        Expanded(
          flex: 1,
          child: Stack(
            children: [
              // Animated particles
              ...List.generate(
                15,
                (index) => _buildFloatingParticle(
                  index,
                  screenWidth * 0.5,
                  screenHeight,
                ),
              ),
              // Main content
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Animated logo
                      _buildAnimatedLogo(
                        screenWidth * 0.5,
                        screenHeight,
                        false,
                        isLandscape: true,
                      ),
                      SizedBox(height: screenHeight * 0.03),

                      // Title
                      ShaderMask(
                        shaderCallback:
                            (bounds) => const LinearGradient(
                              colors: [Colors.white, Color(0xFFE8F4FD)],
                            ).createShader(bounds),
                        child: Text(
                          'Personal\nAssistant AI',
                          style: TextStyle(
                            fontSize:
                                screenHeight < 500
                                    ? 20
                                    : (screenWidth > 800 ? 28 : 24),
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.02),

                      // Subtitle
                      Text(
                        'Jarvis for your daily tasks',
                        style: TextStyle(
                          fontSize: screenHeight < 500 ? 12 : 14,
                          color: Colors.white.withOpacity(0.6),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Right side - Actions
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Main chat button
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildMainChatButton(context, isLandscape: true),
                ),
                SizedBox(height: screenHeight * 0.05),

                // Feature cards in landscape
                _buildLandscapeFeatureCards(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingParticle(int index, double maxWidth, double maxHeight) {
    final random = (index * 17 + 23) % 100;
    final size = 3.0 + (random % 4);
    final left = (random * 3.7) % maxWidth;
    final top = 50 + (random % (maxHeight * 0.4));
    final animationDelay = (random % 3000).toDouble();

    return Positioned(
      left: left,
      top: top,
      child: AnimatedBuilder(
        animation: _backgroundController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(
              10 *
                  Math.sin(
                    (_backgroundController.value * 2 * Math.pi) +
                        (animationDelay / 1000),
                  ),
              20 *
                  Math.cos(
                    (_backgroundController.value * 2 * Math.pi) +
                        (animationDelay / 1000),
                  ),
            ),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(size / 2),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnimatedLogo(
    double screenWidth,
    double screenHeight,
    bool isTablet, {
    bool isLandscape = false,
  }) {
    double logoSize;
    if (isLandscape) {
      logoSize = screenHeight < 500 ? 80.0 : 100.0;
    } else {
      logoSize = isTablet ? 140.0 : (screenWidth < 360 ? 100.0 : 120.0);
    }

    return AnimatedBuilder(
      animation: _backgroundController,
      builder: (context, child) {
        return Transform.rotate(
          angle: _backgroundController.value * 2 * Math.pi / 4,
          child: Container(
            width: logoSize,
            height: logoSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(logoSize / 4),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    const Color(0xFFFF6B6B),
                    const Color(0xFF4ECDC4),
                    _backgroundAnimation.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF4ECDC4),
                    const Color(0xFFFFE66D),
                    _backgroundAnimation.value,
                  )!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(
              Icons.psychology_outlined,
              size: logoSize * 0.5,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainChatButton(
    BuildContext context, {
    bool isLandscape = false,
  }) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;
    final isTablet = screenWidth > 600;

    double buttonHeight;
    double fontSize;
    double iconSize;

    if (isLandscape) {
      buttonHeight = screenHeight < 500 ? 50.0 : 60.0;
      fontSize = screenHeight < 500 ? 12.0 : 14.0;
      iconSize = screenHeight < 500 ? 16.0 : 18.0;
    } else {
      buttonHeight = isTablet ? 75.0 : (screenWidth < 360 ? 60.0 : 70.0);
      fontSize = isTablet ? 22.0 : (screenWidth < 360 ? 14.0 : 16.0);
      iconSize = isTablet ? 28.0 : (screenWidth < 360 ? 24.0 : 26.0);
    }

    return Container(
      constraints: BoxConstraints(
        maxWidth: isTablet ? screenWidth * 0.7 : double.infinity,
      ),
      child: GestureDetector(
        onTap: _onChatTap,
        child: Container(
          width: double.infinity,
          height: buttonHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(buttonHeight / 2),
            gradient: const LinearGradient(
              colors: [Color(0xFFFF6B6B), Color(0xFFFF8E8E)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF6B6B).withOpacity(0.4),
                blurRadius: 10,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  color: Colors.white,
                  size: iconSize,
                ),
                SizedBox(width: screenWidth < 360 ? 10 : 15),
                Text(
                  'Start Conversation',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: screenWidth < 360 ? 10 : 15),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: iconSize * 0.7,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCards(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;

    if (screenWidth < 350) {
      // Stack vertically for very small screens
      return Column(
        children: [
          _buildFeatureCard(
            Icons.lightbulb_outline,
            'Creative Ideas',
            'Generate solutions',
            const Color(0xFF4ECDC4),
            context,
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            Icons.code,
            'Code Helper',
            'Programming assistance',
            const Color(0xFFFFE66D),
            context,
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            Icons.auto_awesome,
            'Smart Tasks',
            'Automate your workflow',
            const Color(0xFF9B59B6),
            context,
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildFeatureCard(
            Icons.lightbulb_outline,
            'Creative Ideas',
            'Generate innovative solutions',
            const Color(0xFF4ECDC4),
            context,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildFeatureCard(
            Icons.code,
            'Code Helper',
            'Programming assistance',
            const Color(0xFFFFE66D),
            context,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildFeatureCard(
            Icons.auto_awesome,
            'Smart Tasks',
            'Automate your workflow',
            const Color(0xFF9B59B6),
            context,
          ),
        ),
      ],
    );
  }

  Widget _buildLandscapeFeatureCards(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildFeatureCard(
                Icons.lightbulb_outline,
                'Creative',
                'Generate solutions',
                const Color(0xFF4ECDC4),
                context,
                isLandscape: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFeatureCard(
                Icons.code,
                'Code Helper',
                'Programming help',
                const Color(0xFFFFE66D),
                context,
                isLandscape: true,
              ),
            ),
          ],
        ),
        SizedBox(height: screenHeight * 0.02),
        Row(
          children: [
            Expanded(
              child: _buildFeatureCard(
                Icons.auto_awesome,
                'Smart Tasks',
                'Automate workflow',
                const Color(0xFF9B59B6),
                context,
                isLandscape: true,
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildFeatureCard(
    IconData icon,
    String title,
    String subtitle,
    Color color,
    BuildContext context, {
    bool isLandscape = false,
  }) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;
    final isTablet = screenWidth > 600;

    double cardHeight;
    double titleSize;
    double subtitleSize;
    double iconSize;

    if (isLandscape) {
      cardHeight = screenHeight < 500 ? 70.0 : 80.0;
      titleSize = screenHeight < 500 ? 11.0 : 12.0;
      subtitleSize = screenHeight < 500 ? 9.0 : 10.0;
      iconSize = screenHeight < 500 ? 18.0 : 20.0;
    } else {
      cardHeight = isTablet ? 130.0 : (screenWidth < 350 ? 120.0 : 150.0);
      titleSize = isTablet ? 15.0 : (screenWidth < 350 ? 12.0 : 14.0);
      subtitleSize = isTablet ? 12.0 : (screenWidth < 350 ? 6.0 : 8.0);
      iconSize = isTablet ? 26.0 : (screenWidth < 350 ? 20.0 : 22.0);
    }

    return Container(
      height: cardHeight,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: iconSize),
            ),
            SizedBox(height: isLandscape ? 4 : 8),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontSize: titleSize,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: isLandscape ? 1 : 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: isLandscape ? 2 : 4),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.grey[300],
                fontFamily: 'Poppins',
                fontSize: subtitleSize,
              ),
              textAlign: TextAlign.center,
              maxLines: isLandscape ? 1 : 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods for responsive sizing
  double _getResponsiveFontSize(
    double screenWidth,
    double screenHeight,
    double small,
    double medium,
    double large,
  ) {
    if (screenWidth > 600) return large;
    if (screenWidth < 360 || screenHeight < 650) return small;
    return medium;
  }

  double _getResponsiveHeight(
    double screenHeight,
    double small,
    double medium,
    double large,
  ) {
    if (screenHeight > 850) return large;
    if (screenHeight < 650) return small;
    return medium;
  }

  double _getResponsivePadding(
    double screenWidth,
    double small,
    double medium,
    double large,
  ) {
    if (screenWidth > 600) return large;
    if (screenWidth < 360) return small;
    return medium;
  }
}
