import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:task/message.dart';

class ChatScreenMistral extends StatefulWidget {
  const ChatScreenMistral({super.key});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreenMistral>
    with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final List<Message> _messages = [];
  bool _isLoading = false;
  bool _isTyping = false;
  late AnimationController _animationController;
  late AnimationController _fabAnimationController;
  late AnimationController _typingAnimationController;
  late Animation<double> _fabScaleAnimation;
  late Animation<double> _typingAnimation;

  // Replace with your actual Hugging Face token
  late String HF_TOKEN;
  // Updated API URL for Featherless AI provider
  static const String API_URL =
      'https://router.huggingface.co/v1/chat/completions';

  @override
  void initState() {
    super.initState();
    // Load HF_TOKEN from .env file
    HF_TOKEN = dotenv.env['HF_TOKEN'] ?? '';
    if (HF_TOKEN.isEmpty) {
      print('Warning: HF_TOKEN not found in .env file');
    }
    _animationController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );

    _fabAnimationController = AnimationController(
      duration: Duration(milliseconds: 200),
      vsync: this,
    );

    _typingAnimationController = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _fabScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fabAnimationController,
        curve: Curves.elasticOut,
      ),
    );

    _typingAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _typingAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Add welcome message with animation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _addWelcomeMessage();
    });

    _controller.addListener(() {
      if (_controller.text.isNotEmpty && !_fabAnimationController.isCompleted) {
        _fabAnimationController.forward();
      } else if (_controller.text.isEmpty &&
          _fabAnimationController.isCompleted) {
        _fabAnimationController.reverse();
      }
    });
  }

  void _addWelcomeMessage() {
    setState(() {
      _messages.add(
        Message(
          content:
              "Hello! I'm Mistral-7B! Your intelligent AI assistant powered by Featherless AI! ✨🚀",
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
    });
    _scrollToBottom();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _animationController.dispose();
    _fabAnimationController.dispose();
    _typingAnimationController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    // Haptic feedback
    HapticFeedback.lightImpact();

    final userMessage = _controller.text.trim();
    _controller.clear();

    setState(() {
      _messages.add(
        Message(content: userMessage, isUser: true, timestamp: DateTime.now()),
      );
      _isLoading = true;
      _isTyping = true;
    });

    // Only scroll to bottom for user messages
    _scrollToBottom();

    // Simulate typing delay
    await Future.delayed(Duration(milliseconds: 800));

    setState(() {
      _messages.add(
        Message(
          content: "",
          isUser: false,
          timestamp: DateTime.now(),
          isLoading: true,
        ),
      );
    });

    try {
      final response = await _queryFeatherlessAPI(userMessage);
      setState(() {
        _messages.removeLast(); // Remove loading message
        _messages.add(
          Message(content: response, isUser: false, timestamp: DateTime.now()),
        );
        _isLoading = false;
        _isTyping = false;
      });

      // Smoothly scroll to the beginning of the new AI message
      _scrollToNewMessage();
    } catch (e) {
      setState(() {
        _messages.removeLast(); // Remove loading message
        _messages.add(
          Message(
            content:
                'Sorry, I encountered an error. Please try again. 😔\nError: ${e.toString()}',
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );
        _isLoading = false;
        _isTyping = false;
      });

      // Smoothly scroll to the error message
      _scrollToNewMessage();
    }
  }

  Future<String> _queryFeatherlessAPI(String message) async {
    final headers = {
      'Authorization': 'Bearer $HF_TOKEN',
      'Content-Type': 'application/json',
    };

    // Build conversation history for context
    List<Map<String, String>> conversationHistory = [];

    // Add recent conversation history (last 10 messages to avoid token limits)
    int startIndex = math.max(0, _messages.length - 10);
    for (int i = startIndex; i < _messages.length; i++) {
      final msg = _messages[i];
      if (!msg.isLoading && msg.content.isNotEmpty) {
        conversationHistory.add({
          'role': msg.isUser ? 'user' : 'assistant',
          'content': msg.content,
        });
      }
    }

    // Add the current message
    conversationHistory.add({'role': 'user', 'content': message});

    // Updated payload for Featherless AI with Mistral model
    final payload = {
      'messages': conversationHistory,
      'model': 'mistralai/Mistral-7B-Instruct-v0.2:featherless-ai',
      'max_tokens': 2048,
      'temperature': 0.7,
      'top_p': 0.9,
      'stream': false,
    };

    try {
      final response = await http.post(
        Uri.parse(API_URL),
        headers: headers,
        body: json.encode(payload),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Handle the response structure (OpenAI compatible format)
        if (data['choices'] != null && data['choices'].isNotEmpty) {
          final content = data['choices'][0]['message']['content'];
          if (content != null && content.isNotEmpty) {
            return content.toString().trim();
          } else {
            return 'I received an empty response. Please try rephrasing your question.';
          }
        } else {
          return 'Sorry, I couldn\'t process that request. Please try again.';
        }
      } else {
        // Handle different error status codes
        String errorMessage = 'Failed to get response (${response.statusCode})';

        try {
          final errorData = json.decode(response.body);
          if (errorData['error'] != null) {
            errorMessage +=
                ': ${errorData['error']['message'] ?? errorData['error']}';
          }
        } catch (e) {
          errorMessage += ': ${response.body}';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      print('Error in _queryFeatherlessAPI: $e');
      rethrow;
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // New method to scroll to the beginning of the new AI message
  void _scrollToNewMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && _messages.length >= 2) {
        // Calculate the position of the second-to-last message (which should be the start of the new AI response)
        final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
        if (renderBox != null) {
          // Estimate the position based on message count and average message height
          // This is a rough calculation - you might need to adjust based on your actual message heights
          double estimatedMessageHeight =
              100.0; // Adjust this value based on your average message height
          double targetPosition = math.max(
            0,
            (_messages.length - 2) * estimatedMessageHeight,
          );

          // Make sure we don't scroll beyond the available content
          double maxScroll = _scrollController.position.maxScrollExtent;
          targetPosition = math.min(targetPosition, maxScroll);

          _scrollController.animateTo(
            targetPosition,
            duration: Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0C29), Color(0xFF24243e), Color(0xFF302B63)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildEnhancedAppBar(),
              Expanded(child: _buildMessagesList()),
              _buildEnhancedInputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedAppBar() {
    return Container(
      height: _getResponsiveHeight(context, 80, 60, 100), // Responsive height
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF667EEA).withOpacity(0.9),
            Color(0xFF764BA2).withOpacity(0.9),
            Color(0xFF8360c3).withOpacity(0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF667EEA).withOpacity(0.3),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: _getResponsivePadding(context, 20, 16, 24),
        ),
        child: Row(
          children: [
            // Back Button with glassmorphism effect
            Container(
              width: _getResponsiveSize(context, 30, 28, 32),
              height: _getResponsiveSize(context, 30, 28, 32),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).pop();
                  },
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: _getResponsiveSize(context, 20, 18, 22),
                  ),
                ),
              ),
            ),
            SizedBox(width: _getResponsivePadding(context, 16, 12, 20)),

            // AI Avatar with animated glow
            Container(
              width: _getResponsiveSize(context, 48, 40, 56),
              height: _getResponsiveSize(context, 48, 40, 56),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF4FACFE),
                    Color(0xFF00F2FE),
                    Color(0xFF43CBFF),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFF4FACFE).withOpacity(0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: _typingAnimation,
                builder: (context, child) {
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow:
                          _isTyping
                              ? [
                                BoxShadow(
                                  color: Color(
                                    0xFF4FACFE,
                                  ).withOpacity(0.8 * _typingAnimation.value),
                                  blurRadius: 30,
                                  spreadRadius: 5,
                                ),
                              ]
                              : null,
                    ),
                    child: Icon(
                      Icons.psychology_rounded, // Changed icon for Mistral
                      color: Colors.white,
                      size: _getResponsiveSize(context, 28, 24, 32),
                    ),
                  );
                },
              ),
            ),
            SizedBox(width: _getResponsivePadding(context, 16, 12, 20)),

            // Title and Status
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Mistral-7B', // Updated name with provider
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: _getResponsiveFontSize(context, 18, 14, 22),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color:
                              _isTyping ? Color(0xFFFFEB3B) : Color(0xFF4CAF50),
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [
                            BoxShadow(
                              color: (_isTyping
                                      ? Color(0xFFFFEB3B)
                                      : Color(0xFF4CAF50))
                                  .withOpacity(0.5),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _isTyping
                              ? 'Thinking...'
                              : 'Ready to Help • Advanced Reasoning', // Updated status
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: _getResponsiveFontSize(
                              context,
                              10,
                              8,
                              12,
                            ),
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesList() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0F0C29).withOpacity(0.7),
            Color(0xFF24243e).withOpacity(0.8),
            Color(0xFF302B63).withOpacity(0.9),
          ],
        ),
      ),
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(
          vertical: _getResponsivePadding(context, 20, 16, 24),
          horizontal: _getResponsivePadding(context, 16, 12, 20),
        ),
        itemCount: _messages.length,
        itemBuilder: (context, index) {
          return AnimatedContainer(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _buildEnhancedMessageBubble(_messages[index], index),
          );
        },
      ),
    );
  }

  Widget _buildEnhancedMessageBubble(Message message, int index) {
    final isUser = message.isUser;
    final isLastMessage = index == _messages.length - 1;

    return Container(
      margin: EdgeInsets.only(
        bottom: _getResponsivePadding(context, 16, 12, 20),
      ),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) _buildEnhancedAvatar(false),
          if (!isUser)
            SizedBox(width: _getResponsivePadding(context, 12, 8, 16)),

          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              decoration: BoxDecoration(
                gradient:
                    isUser
                        ? LinearGradient(
                          colors: [
                            Color(0xFF667EEA),
                            Color(0xFF764BA2),
                            Color(0xFF8360c3),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                        : LinearGradient(
                          colors: [
                            Color(0xFF2C3E50).withOpacity(0.9),
                            Color(0xFF34495E).withOpacity(0.9),
                            Color(0xFF4A6741).withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(25),
                  topRight: Radius.circular(25),
                  bottomLeft: Radius.circular(isUser ? 25 : 8),
                  bottomRight: Radius.circular(isUser ? 8 : 25),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isUser ? Color(0xFF667EEA) : Color(0xFF2C3E50))
                        .withOpacity(0.3),
                    blurRadius: 15,
                    offset: Offset(0, 5),
                    spreadRadius: 1,
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: _getResponsivePadding(context, 20, 16, 24),
                  vertical: _getResponsivePadding(context, 16, 12, 20),
                ),
                child:
                    message.isLoading
                        ? _buildEnhancedTypingIndicator()
                        : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.content,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: _getResponsiveFontSize(
                                  context,
                                  16,
                                  14,
                                  18,
                                ),
                                height: 1.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            if (isLastMessage && !isUser) SizedBox(height: 8),
                            if (isLastMessage && !isUser)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: _getResponsiveSize(
                                      context,
                                      12,
                                      10,
                                      14,
                                    ),
                                    color: Colors.white.withOpacity(0.6),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    _formatTime(message.timestamp),
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.6),
                                      fontSize: _getResponsiveFontSize(
                                        context,
                                        11,
                                        9,
                                        13,
                                      ),
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
              ),
            ),
          ),

          if (isUser)
            SizedBox(width: _getResponsivePadding(context, 12, 8, 16)),
          if (isUser) _buildEnhancedAvatar(true),
        ],
      ),
    );
  }

  Widget _buildEnhancedAvatar(bool isUser) {
    return Container(
      width: _getResponsiveSize(context, 36, 32, 40),
      height: _getResponsiveSize(context, 36, 32, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              isUser
                  ? [Color(0xFFFF6B6B), Color(0xFFFFE66D), Color(0xFFFF8E53)]
                  : [Color(0xFF4FACFE), Color(0xFF00F2FE), Color(0xFF43CBFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (isUser ? Color(0xFFFF6B6B) : Color(0xFF4FACFE)).withOpacity(
              0.4,
            ),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
      ),
      child: Icon(
        isUser
            ? Icons.person_rounded
            : Icons.psychology_rounded, // Icon for Mistral
        color: Colors.white,
        size: _getResponsiveSize(context, 20, 18, 22),
      ),
    );
  }

  Widget _buildEnhancedTypingIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _typingAnimation,
          builder: (context, child) {
            final delay = index * 0.2;
            final animationValue = math.sin(
              (_typingAnimation.value * 2 * math.pi) + delay,
            );
            return Container(
              margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
              child: Transform.translate(
                offset: Offset(0, animationValue * 3),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.3),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildEnhancedInputArea() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        _getResponsivePadding(context, 20, 16, 24),
        _getResponsivePadding(context, 16, 12, 20),
        _getResponsivePadding(context, 20, 16, 24),
        _getResponsivePadding(context, 20, 16, 24),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF1A1F2E).withOpacity(0.95),
            Color(0xFF2C3E50).withOpacity(0.95),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF2C3E50).withOpacity(0.8),
                    Color(0xFF34495E).withOpacity(0.8),
                  ],
                ),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withOpacity(0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _getResponsiveFontSize(context, 16, 14, 18),
                  fontWeight: FontWeight.w400,
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Type your prompt here...',
                  hintStyle: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: _getResponsiveFontSize(context, 10, 14, 18),
                    fontWeight: FontWeight.w300,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: _getResponsivePadding(context, 24, 20, 28),
                    vertical: _getResponsivePadding(context, 16, 12, 20),
                  ),
                  prefixIcon: Container(
                    padding: EdgeInsets.all(12),
                    child: Icon(
                      Icons.psychology_rounded, // Icon for Mistral
                      color: Colors.white.withOpacity(0.6),
                      size: _getResponsiveSize(context, 20, 18, 22),
                    ),
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          SizedBox(width: _getResponsivePadding(context, 16, 12, 20)),

          // Enhanced Send Button
          AnimatedBuilder(
            animation: _fabScaleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _controller.text.isEmpty ? 0.8 : 1.0,
                child: GestureDetector(
                  onTap: _isLoading ? null : _sendMessage,
                  child: Container(
                    width: _getResponsiveSize(context, 56, 48, 64),
                    height: _getResponsiveSize(context, 56, 48, 64),
                    decoration: BoxDecoration(
                      gradient:
                          _isLoading
                              ? LinearGradient(
                                colors: [
                                  Colors.grey.withOpacity(0.6),
                                  Colors.grey.shade400.withOpacity(0.6),
                                ],
                              )
                              : LinearGradient(
                                colors: [
                                  Color(0xFF667EEA),
                                  Color(0xFF764BA2),
                                  Color(0xFF8360c3),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color:
                              _isLoading
                                  ? Colors.transparent
                                  : Color(0xFF667EEA).withOpacity(0.4),
                          blurRadius: 15,
                          offset: Offset(0, 6),
                          spreadRadius: 2,
                        ),
                      ],
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child:
                        _isLoading
                            ? Container(
                              padding: EdgeInsets.all(
                                _getResponsivePadding(context, 16, 12, 20),
                              ),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white.withOpacity(0.8),
                                ),
                              ),
                            )
                            : Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: _getResponsiveSize(context, 26, 22, 30),
                            ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${time.day}/${time.month}';
    }
  }

  // Responsive helper methods for different screen sizes
  double _getResponsiveFontSize(
    BuildContext context,
    double base,
    double small,
    double large,
  ) {
    double screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return small;
    } else if (screenWidth > 600) {
      return large;
    }
    return base;
  }

  double _getResponsiveSize(
    BuildContext context,
    double base,
    double small,
    double large,
  ) {
    double screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return small;
    } else if (screenWidth > 600) {
      return large;
    }
    return base;
  }

  double _getResponsivePadding(
    BuildContext context,
    double base,
    double small,
    double large,
  ) {
    double screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return small;
    } else if (screenWidth > 600) {
      return large;
    }
    return base;
  }

  double _getResponsiveHeight(
    BuildContext context,
    double base,
    double small,
    double large,
  ) {
    double screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 360) {
      return small;
    } else if (screenWidth > 600) {
      return large;
    }
    return base;
  }
}
