import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:task/chat/chat_screen_qween.dart';
import 'package:task/chat/deepseek.dart';
import 'package:task/chat/kimi.dart';
import 'package:task/chat/lama.dart';
import 'package:task/chat/mistral.dart';
import 'package:task/chat/phi_4.dart';
// Import your chat screens here
// import 'chat_screen_qween.dart';
// import 'chat_screen_claude.dart';
// import 'chat_screen_gpt.dart';
// import 'chat_screen_gemini.dart';

class ModelData {
  final String name;
  final String description;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final Color glowColor;
  final Widget Function() page; // Changed from route to page builder
  final List<String> capabilities;
  final bool isNew;
  final bool isPopular;

  ModelData({
    required this.name,
    required this.description,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.glowColor,
    required this.page, // Page builder function
    required this.capabilities,
    this.isNew = false,
    this.isPopular = false,
  });

  // Method to navigate to the page using GetX
  void navigateToPage() {
    HapticFeedback.lightImpact();
    Get.to(() => page());
  }

  // Alternative method with transition options
  void navigateToPageWithTransition({
    Transition? transition,
    Duration? duration,
  }) {
    HapticFeedback.lightImpact();
    Get.to(
      () => page(),
      transition: transition ?? Transition.fadeIn,
      duration: duration ?? const Duration(milliseconds: 300),
    );
  }
}

class ModelListScreen extends StatefulWidget {
  const ModelListScreen({super.key});

  @override
  _ModelListScreenState createState() => _ModelListScreenState();
}

class _ModelListScreenState extends State<ModelListScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _floatingAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _floatingAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    );

    _floatingAnimationController = AnimationController(
      duration: Duration(milliseconds: 3000),
      vsync: this,
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(0.3, 1.0, curve: Curves.elasticOut),
      ),
    );

    _floatingAnimation = Tween<double>(begin: -10.0, end: 10.0).animate(
      CurvedAnimation(
        parent: _floatingAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _floatingAnimationController.dispose();
    super.dispose();
  }

  // Model data structure with GetX navigation
  final List<ModelData> models = [
    ModelData(
      name: 'Qwen3-Coder',
      description: 'Advanced coding assistant with 480B parameters',
      subtitle: 'Best for coding, debugging & technical tasks',
      icon: Icons.code_rounded,
      gradientColors: [Color(0xFF667EEA), Color(0xFF764BA2), Color(0xFF8360c3)],
      glowColor: Color(0xFF667EEA),
      page: () => ChatScreenQween(), // Replace with your actual screen
      capabilities: ['Coding', 'Debugging', 'Architecture', 'Code Review'],
      isPopular: true,
    ),
    ModelData(
      name: 'Deepseek-R1',
      description: 'Anthropic\'s most capable AI assistant',
      subtitle: 'Perfect for analysis, writing & reasoning',
      icon: Icons.psychology_rounded,
      gradientColors: [Color(0xFF4FACFE), Color(0xFF00F2FE), Color(0xFF43CBFF)],
      glowColor: Color(0xFF4FACFE),
      page: () => Deepseek(), // Replace with your actual screen
      capabilities: ['Analysis', 'Writing', 'Research', 'Reasoning'],
      isNew: true,
    ),
    ModelData(
      name: 'Llama-3.1-8B-Instruct',
      description: 'Meta\'s most advanced language model',
      subtitle: 'Versatile AI for any creative task',
      icon: Icons.auto_awesome_rounded,
      gradientColors: [Color(0xFFFF6B6B), Color(0xFFFFE66D), Color(0xFFFF8E53)],
      glowColor: Color(0xFFFF6B6B),
      page: () => ChatScreenLama(), // Replace with your actual screen
      capabilities: ['Creative', 'Anserwring', 'General'],
      isPopular: false,
    ),
    ModelData(
      name: 'Mistral-7B',
      description: 'Google\'s multimodal AI assistant',
      subtitle: 'Advanced reasoning with vision capabilities',
      icon: Icons.diamond_rounded,
      gradientColors: [Color(0xFF11998E), Color(0xFF38EF7D), Color(0xFF32CD32)],
      glowColor: Color(0xFF11998E),
      page: () => ChatScreenMistral(), // Replace with your actual screen
      capabilities: ['Multimodal', 'Vision', 'Analysis', 'Creative'],
      isNew: false,
    ),
    ModelData(
      name: 'Kimi-K2-Instruct',
      description: 'Moonshotai\'s open-source language model',
      subtitle: 'Efficient and powerful for various tasks',
      icon: Icons.memory_rounded,
      gradientColors: [Color(0xFF8E2DE2), Color(0xFF4A00E0), Color(0xFF6A4C93)],
      glowColor: Color(0xFF8E2DE2),
      page: () => ChatScreenKimi(), // Replace with your actual screen
      capabilities: ['Open Source', 'Efficient', 'General', 'Research'],
      isPopular: false,
    ),
    ModelData(
      name: 'Microsoft Phi-4I',
      description: 'American AI with strong performance',
      subtitle: 'Balanced performance for professional use',
      icon: Icons.wind_power_rounded,
      gradientColors: [Color(0xFFFF9A8B), Color(0xFFFAD0C4), Color(0xFFFFB347)],
      glowColor: Color(0xFFFF9A8B),
      page: () => ChatScreenPhi(), // Replace with your actual screen
      capabilities: ['Professional', 'Efficient', 'Multilingual', 'Fast'],
      isNew: false,
    ),
  ];

  void _navigateToChat(ModelData model) {
    // Use the model's built-in navigation method
    model.navigateToPage();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0C29),
              Color(0xFF24243e),
              Color(0xFF302B63),
              Color(0xFF1A1F2E),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [_buildHeader(), Expanded(child: _buildModelGrid())],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: Container(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: Get.back,
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                        ),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF667EEA),
                              Color(0xFF764BA2),
                              Color(0xFF8360c3),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xFF667EEA).withOpacity(0.5),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.smart_toy_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI Models',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              'Choose your AI assistant',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 16,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF667EEA).withOpacity(0.1),
                          Color(0xFF764BA2).withOpacity(0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Colors.white.withOpacity(0.8),
                          size: 18,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Tap any model to start chatting',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 14,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModelGrid() {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: GridView.builder(
                physics: BouncingScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                  childAspectRatio: 2.2,
                  mainAxisSpacing: 20,
                ),
                itemCount: models.length,
                itemBuilder: (context, index) {
                  return _buildModelCard(models[index], index);
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModelCard(ModelData model, int index) {
    return AnimatedBuilder(
      animation: _floatingAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            math.sin((index * 0.5) + (_floatingAnimation.value * 0.02)) * 3,
          ),
          child: GestureDetector(
            onTap: () => _navigateToChat(model),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: model.gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: model.glowColor.withOpacity(0.3),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                    spreadRadius: 2,
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withOpacity(0.2),
                  width: 1.5,
                ),
              ),
              child: Stack(
                children: [
                  // Background pattern
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.1),
                            Colors.transparent,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),

                  // Content
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: Row(
                      children: [
                        // Left side - Icon and main info
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Icon(
                                      model.icon,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                model.name,
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontFamily: 'Poppins',
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            if (model.isNew) ...[
                                              SizedBox(width: 4),
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Color(0xFF4CAF50),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  'NEW',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 8,
                                                    fontFamily: 'Poppins',
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            if (model.isPopular) ...[
                                              SizedBox(width: 8),
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 1,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Color(0xFFFF9800),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  'POPULAR',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10,
                                                    fontFamily: 'Poppins',
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          model.subtitle,
                                          style: TextStyle(
                                            fontFamily: 'Poppins',

                                            color: Colors.white.withOpacity(
                                              0.9,
                                            ),
                                            fontSize: 8,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12),
                              Text(
                                model.description,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 12,
                                  fontFamily: 'Poppins',
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),

                        SizedBox(width: 16),

                        // Right side - Capabilities and arrow
                        Expanded(
                          flex: 1,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    model.capabilities.take(3).map((
                                      capability,
                                    ) {
                                      return Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withOpacity(
                                              0.3,
                                            ),
                                            width: 0.5,
                                          ),
                                        ),
                                        child: Text(
                                          capability,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                              ),
                              SizedBox(height: 9),
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
