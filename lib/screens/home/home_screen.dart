import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled/models/app_theme.dart';
import 'package:untitled/models/chat_message.dart';
import 'package:untitled/screens/dashboard_screen.dart';
import 'package:untitled/screens/social_login_screen.dart';
import 'package:untitled/services/chat_service.dart';
import 'package:untitled/services/persistence_service.dart';
import 'package:untitled/helpers/database_helper.dart';
import 'package:untitled/helpers/responsive_helper.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'widgets/message_bubble.dart';
import 'package:untitled/theme/app_colors.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  // --- STATE AND SERVICES ---
  final PersistenceService _persistence = PersistenceService();
  final ChatService _chatService = ChatService();
  List<ChatMessage> _messages = [];
  bool _isBotThinking = false;
  bool _isDarkMode = false;
  late AppTheme _appTheme;
  bool isDatabaseMode = false;
  bool _isSidebarExpanded = true;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late AnimationController _sendBtnAnim;
  String _conversationId = 'conv-${DateTime.now().millisecondsSinceEpoch}';
  final List<String> _conversationKeys = [];
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  // Performance optimization: Cache color scheme
  Map<String, Color>? _cachedColorScheme;
  bool _isDisposed = false;

  // Dynamic Color Scheme based on theme with caching
  Map<String, Color> get _colorScheme {
    if (_cachedColorScheme != null) return _cachedColorScheme!;
    
    _cachedColorScheme = AppColors.getColorScheme(_isDarkMode);
    
    return _cachedColorScheme!;
  }

  @override
  void initState() {
    super.initState();
    _appTheme = AppTheme(isDark: _isDarkMode);
    _sendBtnAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      lowerBound: 0.8,
      upperBound: 1.2,
    );
    _initialize();
    
    // Clear any existing repetitive messages
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed) {
        _clearRepetitiveMessages();
      }
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _chatService.dispose();
    _textController.dispose();
    _scrollController.dispose();
    _sendBtnAnim.dispose();
    super.dispose();
  }

  void _initialize() async {
    try {
      final isDark = await _persistence.isDarkMode();
      final keys = await _persistence.getConversationKeys();
      
      if (_isDisposed) return;
      
      setState(() {
        _isDarkMode = isDark;
        _appTheme = AppTheme(isDark: _isDarkMode);
        _conversationKeys.clear();
        _conversationKeys.addAll(keys);
        _cachedColorScheme = null; // Reset cache
      });
      
      if (keys.isNotEmpty) {
        await _switchConversation(keys.first, fromInit: true);
      } else {
        _startNewChat(showSnackbar: false);
      }
      
      _chatService.connect();
      _chatService.stream.listen(
        _onMessageReceived, 
        onError: (e) => _onMessageReceived({'error': e.toString()})
      );
    } catch (e) {
      debugPrint('❌ Error during initialization: $e');
      if (!_isDisposed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Initialization error: $e'),
            backgroundColor: _colorScheme['error'],
          ),
        );
      }
    }
  }

  void _onMessageReceived(Map<String, dynamic> data) {
    if (!mounted || _isDisposed) return;

    try {
      setState(() => _isBotThinking = false);
      _messages.removeWhere((msg) => msg.isTemp);

      // Check for duplicate messages to prevent repetition
      final responseText = data['message'] ?? data['answer'] ?? '';
      
      // Debug logging to see what messages are being received
      debugPrint('📨 Received message data: $data');
      debugPrint('📝 Response text: "$responseText"');
      debugPrint('📏 Response length: ${responseText.toString().length}');
      
      // Skip system messages and connection status
      final systemMessages = [
        "Connection lost",
        "Attempting to reconnect",
        "Connected to backend server",
        "Backend server connected",
        "WebSocket connected",
        "Connection established",
        "Reconnecting",
        "Connection restored"
      ];
      
      for (final systemMsg in systemMessages) {
        if (responseText.toString().toLowerCase().contains(systemMsg.toLowerCase())) {
          debugPrint('⚠️ System message detected, skipping: $systemMsg');
          return;
        }
      }
      
      // Skip repetitive messages (only if they're truly repetitive)
      final repetitivePatterns = [
        "I'm ready to assist you with any questions",
        "Hello! I'm here to help",
        "What would you like to know or discuss",
        "What's on your mind",
        "Do you have a specific question",
        "How can I assist you",
        "I'm here to help",
        "What can I help you with",
        "Feel free to ask",
        "I'm ready to help",
        "I'm ready to assist with your questions",
        "Please ask something specific"
      ];
      
      bool isRepetitive = false;
      for (final pattern in repetitivePatterns) {
        if (responseText.toString().toLowerCase().contains(pattern.toLowerCase()) && 
            _messages.any((msg) => msg.text.toLowerCase().contains(pattern.toLowerCase()))) {
          debugPrint('⚠️ Repetitive message detected, skipping: $pattern');
          isRepetitive = true;
          break;
        }
      }
      
      // Also check for very short generic responses (but allow legitimate short answers)
      if (responseText.toString().trim().length < 20 && 
          (responseText.toString().toLowerCase().contains('hello') || 
           responseText.toString().toLowerCase().contains('hi') ||
           responseText.toString().toLowerCase().contains('help'))) {
        debugPrint('⚠️ Generic short greeting detected, skipping');
        isRepetitive = true;
      }
      
      if (isRepetitive) {
        debugPrint('🚫 Message filtered out as repetitive');
        return;
      }
      
      debugPrint('✅ Message passed filtering, processing...');

      // Handle different error formats
      if (data.containsKey('error') && data['error'] == true) {
        // Handle error responses
        final error = data['error'];
        final suggestions = data['suggestions'];
        
        String errorMessage = 'An error occurred';
        String suggestionsText = '';
        
        if (error != null && error != true) {
          errorMessage = error.toString();
        }
        
        if (suggestions != null && suggestions is List) {
          suggestionsText = suggestions.join('\n• ');
        }

        _addMessage(ChatMessage(
            role: 'error',
            text: '$errorMessage\n\nSuggestions:\n• $suggestionsText'
        ));
      }
      else if (data.containsKey('detail') && data['detail'] is Map && data['detail'].containsKey('error')) {
        // Handle FastAPI-style errors with null safety
        final detail = data['detail'] as Map;
        final error = detail['error'];
        String errorMessage = 'Backend Error';
        
        if (error != null) {
          errorMessage = 'Backend Error: ${error.toString()}';
        }
        
        _addMessage(ChatMessage(
            role: 'error',
            text: errorMessage
        ));
      }
      else if (data.containsKey('success') && data['success'] == false) {
        // Handle success: false responses
        final error = data['error'] ?? 'Unknown error';
        _addMessage(ChatMessage(
            role: 'error',
            text: 'Backend Error: $error'
        ));
      }
      else {
        // Handle successful response from the new backend format
        final uiComponent = data['uiComponent'] ?? data['ui_component']; // Handle both formats for backward compatibility
        final skipDisplay = data['skip_display'] ?? false;

        // Debug: Log the entire response structure
        debugPrint('🔍 Full response data: $data');
        debugPrint('🔍 UI Component: $uiComponent');
        debugPrint('🔍 Response text: "$responseText"');
        debugPrint('🔍 UI Component type: ${uiComponent.runtimeType}');
        if (uiComponent != null) {
          debugPrint('🔍 UI Component keys: ${(uiComponent as Map<String, dynamic>).keys.toList()}');
        }

        // Skip displaying if the backend marked it as skip_display
        if (skipDisplay) {
          debugPrint('⚠️ Skipping display of repetitive message');
          return;
        }

        // Enhanced empty response detection
        final hasValidText = responseText.toString().trim().isNotEmpty;
        final hasValidUIComponent = uiComponent != null && uiComponent is Map<String, dynamic>;
        
        // Also check for table/chart data in other possible formats
        final hasTableData = data.containsKey('table') || data.containsKey('chart') || data.containsKey('data');
        final hasAnyUIComponent = hasValidUIComponent || hasTableData;
        
        debugPrint('🔍 Has valid text: $hasValidText');
        debugPrint('🔍 Has valid UI component: $hasValidUIComponent');
        debugPrint('🔍 Has table/chart data: $hasTableData');
        
        // Only add message if there's valid text OR a valid UI component
        if (hasValidText || hasAnyUIComponent) {
          debugPrint('✅ Adding AI message: "$responseText"');
          
          // Try to extract UI component from different possible formats
          Map<String, dynamic>? finalUIComponent = uiComponent;
          if (!hasValidUIComponent && hasTableData) {
            // Try to construct UI component from table/chart data
            if (data.containsKey('table')) {
              finalUIComponent = {
                'component_type': 'table',
                'headers': data['table']['headers'] ?? [],
                'rows': data['table']['rows'] ?? [],
              };
            } else if (data.containsKey('chart')) {
              finalUIComponent = {
                'component_type': 'chart',
                'chart_type': data['chart']['type'] ?? 'bar',
                'title': data['chart']['title'] ?? '',
                'data': data['chart']['data'] ?? [],
              };
            }
          }
          
          _addMessage(ChatMessage(
              role: 'ai',
              text: responseText.toString(),
              uiComponent: finalUIComponent
          ));
        } else {
          debugPrint('⚠️ Empty response detected, skipping');
        }
      }
    } catch (e) {
      debugPrint('❌ Error processing message: $e');
      if (!_isDisposed) {
        _addMessage(ChatMessage(
          role: 'error',
          text: 'Error processing message: $e'
        ));
      }
    }
  }

  void _handleBackendResponse(Map<String, dynamic> data) {
    try {
      final message = data['message']?.toString() ?? '';
      final uiComponent = data['ui_component'];
      final mode = data['mode']?.toString() ?? 'general';
      final skipDisplay = data['skip_display'] == true;
      
      // Skip displaying if explicitly marked to skip
      if (skipDisplay) {
        return;
      }
      
      // Check if this is a valid message (has text or UI component)
      final hasValidText = message.trim().isNotEmpty;
      final hasValidUIComponent = uiComponent != null && uiComponent is Map<String, dynamic>;
      
      // Only add message if it has valid content
      if (hasValidText || hasValidUIComponent) {
        final chatMessage = ChatMessage(
          role: 'ai',
          text: message,
          uiComponent: hasValidUIComponent ? uiComponent : null,
        );
        
        // Check for duplicates by comparing text and UI component
        bool isDuplicate = false;
        if (_messages.isNotEmpty) {
          final lastMessage = _messages.last;
          if (lastMessage.text == message && 
              lastMessage.uiComponent?.toString() == uiComponent?.toString()) {
            isDuplicate = true;
          }
        }
        
        if (!isDuplicate) {
          setState(() {
            _messages.add(chatMessage);
          });
        }
      }
    } catch (e) {
      print('Error handling backend response: $e');
    }
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty || _isBotThinking) return;

    _textController.clear();
    _addMessage(ChatMessage(role: 'user', text: text));

    setState(() {
      _isBotThinking = true;
      _addMessage(ChatMessage(role: 'ai', text: '...', isTemp: true));
    });

    // Let the AI intelligently handle the request without hard-coding
    if (isDatabaseMode) {
      _chatService.queryDatabaseAgent(text);
    } else {
      _chatService.sendGeneralMessage(text);
    }
  }

  void _stopProcessing() {
    _chatService.stopProcessing();
    setState(() {
      _isBotThinking = false;
      _messages.removeWhere((msg) => msg.isTemp);
    });
  }

  void _addMessage(ChatMessage message) {
    try {
      // Skip empty messages (except for temporary thinking indicators)
      if (!message.isTemp && message.text.trim().isEmpty && message.uiComponent == null) {
        debugPrint('⚠️ Skipping empty message');
        return;
      }
      
      if (!_isDisposed) {
        setState(() => _messages.add(message));
        _persistence.saveMessages(_conversationId, _messages);
        _scrollToLast();
      }
    } catch (e) {
      debugPrint('❌ Error adding message: $e');
      if (!_isDisposed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding message: $e'),
            backgroundColor: _colorScheme['error'],
          ),
        );
      }
    }
  }

  void _scrollToLast() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _toggleTheme() async {
    try {
      await _persistence.saveTheme(!_isDarkMode);
      if (!_isDisposed) {
        setState(() {
          _isDarkMode = !_isDarkMode;
          _appTheme = AppTheme(isDark: _isDarkMode);
          _cachedColorScheme = null; // Invalidate cache
        });
      }
    } catch (e) {
      debugPrint('❌ Error toggling theme: $e');
      if (!_isDisposed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error changing theme: $e'),
            backgroundColor: _colorScheme['error'],
          ),
        );
      }
    }
  }

  void _toggleSidebar() {
    setState(() {
      _isSidebarExpanded = !_isSidebarExpanded;
    });
  }

  void _toggleDatabaseMode() async {
    if (!isDatabaseMode) {
      // Check if database is configured before enabling database mode
      final isConfigured = await _chatService.isDatabaseConfigured();
      if (!isConfigured) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Database not configured. Please set up your database connection first.'),
            backgroundColor: _colorScheme['warning'],
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Configure',
              textColor: Colors.white,
              onPressed: () {
                Navigator.pushNamed(context, '/database-connection');
              },
            ),
          ),
        );
        return;
      }
    }
    
    setState(() {
      isDatabaseMode = !isDatabaseMode;
    });
    
    if (isDatabaseMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Database mode enabled. You can now query your database!'),
          backgroundColor: _colorScheme['success'],
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _startNewChat({bool showSnackbar = true}) {
    final newId = 'conv-${DateTime.now().millisecondsSinceEpoch}';
    setState(() {
      _conversationId = newId;
      _messages.clear();
    });
    _persistence.saveConversationKey(newId);
    _conversationKeys.add(newId);
    if (showSnackbar) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('New conversation started'),
          backgroundColor: _colorScheme['success'],
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _clearRepetitiveMessages() {
    setState(() {
      _messages.removeWhere((msg) {
        if (msg.role == 'ai') {
          final text = msg.text.toLowerCase();
          final repetitivePatterns = [
            "i'm ready to assist you with any questions",
            "hello! i'm here to help",
            "what would you like to know or discuss",
            "what's on your mind",
            "do you have a specific question",
            "how can i assist you",
            "i'm here to help",
            "what can i help you with",
            "feel free to ask",
            "i'm ready to help"
          ];
          
          for (final pattern in repetitivePatterns) {
            if (text.contains(pattern)) {
              return true;
            }
          }
          
          // Also remove very short generic responses
          if (text.length < 50 && 
              (text.contains('hello') || text.contains('hi') || text.contains('help'))) {
            return true;
          }
        }
        return false;
      });
    });
    _persistence.saveMessages(_conversationId, _messages);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Repetitive messages cleared'),
        backgroundColor: _colorScheme['info'],
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _switchConversation(String key, {bool fromInit = false}) async {
    final messages = await _persistence.getMessages(key);
      setState(() {
      _conversationId = key;
        _messages = messages;
    });
    if (!fromInit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Switched to conversation: ${key.substring(0, 8)}...'),
          backgroundColor: _colorScheme['info'],
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _deleteConversation(String key) async {
    await _persistence.deleteConversation(key);
    setState(() {
      _conversationKeys.remove(key);
    });
    if (_conversationId == key) {
      if (_conversationKeys.isNotEmpty) {
        await _switchConversation(_conversationKeys.first);
      } else {
        _startNewChat(showSnackbar: false);
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Conversation deleted'),
        backgroundColor: _colorScheme['warning'],
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.logout, color: _colorScheme['error']),
            const SizedBox(width: 8),
            Text('Logout'),
          ],
        ),
        content: Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              
              // Show loading indicator
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: CircularProgressIndicator(),
                ),
              );
              
              try {
                // Clear SharedPreferences
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isLoggedIn', false);
                await prefs.remove('db_type');
                await prefs.remove('db_host');
                await prefs.remove('db_port');
                await prefs.remove('db_name');
                await prefs.remove('db_username');
                await prefs.remove('db_password');
                await prefs.remove('db_use_ssl');
                await prefs.remove('db_timeout');
                
                // Sign out from Firebase
                await FirebaseAuth.instance.signOut();
                
                // Close chat service
                await _chatService.disconnect();
                
                // Close database helper if it's being used
                try {
                  final databaseHelper = DatabaseHelper.instance;
                  await databaseHelper.disconnect();
                } catch (e) {
                  debugPrint('⚠️ Database helper disconnect error: $e');
                  // Continue with logout even if database disconnect fails
                }
                
                // Remove loading dialog
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
                
                // Navigate to login screen and clear entire stack
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const SocialLoginScreen()),
                    (Route<dynamic> route) => false,
                  );
                }
                
              } catch (e) {
                debugPrint('❌ Error during logout: $e');
                
                // Remove loading dialog
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
                
                // Show error message
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Logout failed. Please try again.'),
                      backgroundColor: _colorScheme['error'],
                    ),
                  );
                }
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: _colorScheme['error'],
            ),
            child: Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _navigateToDashboard() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const DashboardScreen()),
    );
  }

  Widget _buildDatabaseConnectionBox() {
    final isSmallMobile = ResponsiveHelper.isSmallMobile(context);
    
    return Container(
      width: isSmallMobile ? double.infinity : 280,
      margin: EdgeInsets.all(isSmallMobile ? 8.0 : 16.0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _colorScheme['surface'],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _colorScheme['border']!,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _colorScheme['shadow']!,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.storage,
                color: _colorScheme['primary'],
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Database Connection',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _colorScheme['primary'],
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.settings,
                  color: _colorScheme['textMuted'],
                  size: 16,
                ),
                onPressed: () {
                  // Navigate to database connection screen
                  Navigator.pushNamed(context, '/database-connection');
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _colorScheme['success'],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Connected to PostgreSQL',
                  style: TextStyle(
                    fontSize: 12,
                    color: _colorScheme['textMuted'],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'localhost:5432/postgres',
            style: TextStyle(
              fontSize: 11,
              color: _colorScheme['textMuted'],
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Add responsive variables
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final isSmallMobile = ResponsiveHelper.isSmallMobile(context);
    final responsivePadding = ResponsiveHelper.getResponsivePaddingValue(context);
    final responsiveIconSize = ResponsiveHelper.getResponsiveIconSize(context);
    final sidebarWidth = isDesktop ? 280.0 : 240.0;
    
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _colorScheme['background'],
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Responsive layout based on screen size
            if (isMobile) {
              return _buildMobileLayout();
            } else {
              return _buildDesktopLayout();
            }
          },
        ),
      ),
      
      // Drawer for mobile
      drawer: isMobile ? _buildMobileDrawer() : null,
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        // Header
        _buildHeader(),
        
        // Messages area
        Expanded(
          child: _buildMessagesArea(),
        ),
        
        // Input area
        _buildInputArea(),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    final isMobile = ResponsiveHelper.isMobile(context);
    
    return Row(
      children: [
        // Sidebar for desktop/tablet
        if (!isMobile) _buildSidebar(),
        
        // Main content area
        Expanded(
          child: Column(
            children: [
              // Header
              _buildHeader(),
              
              // Messages area
              Expanded(
                child: _buildMessagesArea(),
              ),
              
              // Input area
              _buildInputArea(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final responsivePadding = ResponsiveHelper.getResponsivePaddingValue(context);
    final isMobile = ResponsiveHelper.isMobile(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final responsiveIconSize = ResponsiveHelper.getResponsiveIconSize(context);
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: responsivePadding,
        vertical: 16.0,
      ),
      decoration: BoxDecoration(
        color: _colorScheme['surface'],
        border: Border(
          bottom: BorderSide(
            color: _colorScheme['border']!,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: _colorScheme['shadow']!,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Mobile menu button
          if (isMobile)
            IconButton(
              icon: Icon(Icons.menu, color: _colorScheme['primary']),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          
          // Logo and title
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _colorScheme['primary'],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.white,
                    size: responsiveIconSize,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Erina AI Assistant',
                        style: TextStyle(
                          fontSize: isDesktop ? 24 : isTablet ? 20 : 18,
                          fontWeight: FontWeight.bold,
                          color: _colorScheme['primary'],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        isDatabaseMode ? 'Database Mode' : 'Chat Mode',
                        style: TextStyle(
                          fontSize: 12,
                          color: _colorScheme['textMuted'],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Action buttons - responsive layout
          if (!ResponsiveHelper.isSmallMobile(context)) ...[
            // Database mode toggle
            FutureBuilder<bool>(
              future: _chatService.isDatabaseConfigured(),
              builder: (context, snapshot) {
                final isConfigured = snapshot.data ?? false;
                final showWarning = isDatabaseMode && !isConfigured;
                
                return Container(
                  decoration: BoxDecoration(
                    color: isDatabaseMode ? _colorScheme['primary'] : _colorScheme['surfaceLight'],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: showWarning ? _colorScheme['warning']! : _colorScheme['primary']!,
                      width: showWarning ? 2 : 1,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _toggleDatabaseMode,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isDatabaseMode ? Icons.storage : Icons.storage_outlined,
                              size: 16,
                              color: isDatabaseMode ? Colors.white : _colorScheme['primary'],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'DB',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isDatabaseMode ? Colors.white : _colorScheme['primary'],
                              ),
                            ),
                            if (showWarning) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.warning,
                                size: 12,
                                color: Colors.orange,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(width: 8),
            
            // Theme toggle
            IconButton(
              icon: Icon(
                _isDarkMode ? Icons.light_mode : Icons.dark_mode,
                color: _colorScheme['primary'],
              ),
              onPressed: _toggleTheme,
            ),
            
            // Dashboard button
            IconButton(
              icon: Icon(
                Icons.dashboard,
                color: _colorScheme['primary'],
              ),
              onPressed: _navigateToDashboard,
              tooltip: 'Dashboard',
            ),
            
            // New chat button
            IconButton(
              icon: Icon(
                Icons.add,
                color: _colorScheme['primary'],
              ),
              onPressed: _startNewChat,
            ),
            
            // Clear repetitive messages button
            IconButton(
              icon: Icon(
                Icons.cleaning_services,
                color: _colorScheme['warning'],
              ),
              onPressed: _clearRepetitiveMessages,
              tooltip: 'Clear repetitive messages',
            ),
            
            const SizedBox(width: 8),
            
            // Logout button
            IconButton(
              icon: Icon(
                Icons.logout,
                color: _colorScheme['error'],
              ),
              onPressed: _logout,
            ),
          ] else ...[
            // Compact buttons for small mobile
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: _colorScheme['primary']),
              onSelected: (value) {
                switch (value) {
                  case 'database':
                    _toggleDatabaseMode();
                    break;
                  case 'theme':
                    _toggleTheme();
                    break;
                  case 'dashboard':
                    _navigateToDashboard();
                    break;
                  case 'new_chat':
                    _startNewChat();
                    break;
                  case 'clear_repetitive':
                    _clearRepetitiveMessages();
                    break;
                  case 'logout':
                    _logout();
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'database',
                  child: Row(
                    children: [
                      Icon(Icons.storage, color: _colorScheme['primary']),
                      const SizedBox(width: 8),
                      Text('Database Mode'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'theme',
                  child: Row(
                    children: [
                      Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode, color: _colorScheme['primary']),
                      const SizedBox(width: 8),
                      Text('Toggle Theme'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'dashboard',
                  child: Row(
                    children: [
                      Icon(Icons.dashboard, color: _colorScheme['primary']),
                      const SizedBox(width: 8),
                      Text('Dashboard'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'new_chat',
                  child: Row(
                    children: [
                      Icon(Icons.add, color: _colorScheme['primary']),
                      const SizedBox(width: 8),
                      Text('New Chat'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'clear_repetitive',
                  child: Row(
                    children: [
                      Icon(Icons.cleaning_services, color: _colorScheme['warning']),
                      const SizedBox(width: 8),
                      Text('Clear Repetitive Messages'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: _colorScheme['error']),
                      const SizedBox(width: 8),
                      Text('Logout'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final sidebarWidth = isDesktop ? 280.0 : 240.0;
    
    return Container(
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: _colorScheme['surface'],
        border: Border(
          right: BorderSide(
            color: _colorScheme['border']!,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Sidebar header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: _colorScheme['border']!,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                if (_isSidebarExpanded) ...[
                  Icon(
                    Icons.history,
                    color: _colorScheme['primary'],
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Conversations',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _colorScheme['primary'],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                IconButton(
                  icon: Icon(
                    _isSidebarExpanded ? Icons.chevron_left : Icons.chevron_right,
                    color: _colorScheme['primary'],
                  ),
                  onPressed: _toggleSidebar,
                ),
              ],
            ),
          ),
          
          // Conversations list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _conversationKeys.length,
              itemBuilder: (context, index) {
                final key = _conversationKeys[index];
                final isSelected = _conversationId == key;
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: isSelected ? _colorScheme['primaryLight'] : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.chat_bubble_outline,
                      color: isSelected ? Colors.white : _colorScheme['primary'],
                      size: 20,
                    ),
                    title: _isSidebarExpanded ? Text(
                      'Conversation ${index + 1}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.white : _colorScheme['text'],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ) : null,
                    subtitle: _isSidebarExpanded ? Text(
                      key.substring(0, 8) + '...',
                      style: TextStyle(
                        fontSize: 11,
                        color: isSelected ? Colors.white70 : _colorScheme['textMuted'],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ) : null,
                    onTap: () => _switchConversation(key),
                    trailing: _isSidebarExpanded ? IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: isSelected ? Colors.white70 : _colorScheme['error'],
                        size: 16,
                      ),
                      onPressed: () => _deleteConversation(key),
                    ) : null,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileDrawer() {
    return Drawer(
      backgroundColor: _colorScheme['surface'],
      child: Column(
        children: [
          // Drawer header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _colorScheme['primary'],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.white,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Erina AI',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Conversations list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _conversationKeys.length,
              itemBuilder: (context, index) {
                final key = _conversationKeys[index];
                final isSelected = _conversationId == key;
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: isSelected ? _colorScheme['primaryLight'] : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListTile(
                    leading: Icon(
                      Icons.chat_bubble_outline,
                      color: isSelected ? Colors.white : _colorScheme['primary'],
                    ),
                    title: Text(
                      'Conversation ${index + 1}',
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.white : _colorScheme['text'],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      key.substring(0, 8) + '...',
                      style: TextStyle(
                        color: isSelected ? Colors.white70 : _colorScheme['textMuted'],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      _switchConversation(key);
                      Navigator.pop(context);
                    },
                    trailing: IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: isSelected ? Colors.white70 : _colorScheme['error'],
                      ),
                      onPressed: () => _deleteConversation(key),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Dashboard button in drawer
          Container(
            padding: const EdgeInsets.all(16),
            child: ListTile(
              leading: Icon(
                Icons.dashboard,
                color: _colorScheme['primary'],
              ),
              title: Text(
                'Dashboard',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _colorScheme['primary'],
                ),
              ),
              onTap: () {
                Navigator.pop(context); // Close drawer
                _navigateToDashboard();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesArea() {
    final responsivePadding = ResponsiveHelper.getResponsivePaddingValue(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    return Container(
      color: _colorScheme['background'],
      child: _messages.isEmpty
          ? _buildWelcomeMessage()
          : ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(
                horizontal: responsivePadding,
                vertical: 16.0,
              ),
              itemCount: _messages.length,
              // Performance optimization: Add key for better widget recycling
              itemBuilder: (context, index) {
                final message = _messages[index];
                return Padding(
                  key: ValueKey('${message.role}_${index}_${message.text.hashCode}'),
                  padding: const EdgeInsets.only(bottom: 16),
                  child:                     MessageBubble(
                      message: message,
                      colorScheme: _colorScheme,
                      isDesktop: isDesktop,
                      isDarkMode: _isDarkMode,
                    ),
                );
              },
              // Performance optimization: Add cache extent for better scrolling
              cacheExtent: 1000,
              // Performance optimization: Add physics for better scrolling
              physics: const BouncingScrollPhysics(),
            ),
    );
  }

  Widget _buildWelcomeMessage() {
    final responsivePadding = ResponsiveHelper.getResponsivePaddingValue(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    
    return Center(
      child: Container(
        padding: EdgeInsets.all(responsivePadding * 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _colorScheme['primary'],
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(
                Icons.chat_bubble_outline,
                color: Colors.white,
                size: isDesktop ? 48 : isTablet ? 40 : 36,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Welcome to Erina AI!',
              style: TextStyle(
                fontSize: isDesktop ? 32 : isTablet ? 28 : 24,
                fontWeight: FontWeight.bold,
                color: _colorScheme['primary'],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            FutureBuilder<bool>(
              future: _chatService.isDatabaseConfigured(),
              builder: (context, snapshot) {
                final isConfigured = snapshot.data ?? false;
                String message;
                
                if (isDatabaseMode) {
                  if (isConfigured) {
                    message = 'Ask me anything about your database!';
                  } else {
                    message = 'Database mode enabled but not configured. Please set up your database connection.';
                  }
                } else {
                  message = 'I\'m here to help you with any questions.';
                }
                
                return Text(
                  message,
                  style: TextStyle(
                    fontSize: isDesktop ? 18 : isTablet ? 16 : 14,
                    color: isDatabaseMode && !isConfigured 
                        ? _colorScheme['warning'] 
                        : _colorScheme['textMuted'],
                  ),
                  textAlign: TextAlign.center,
                );
              },
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _colorScheme['surfaceLight'],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _colorScheme['border']!,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: _colorScheme['primary'],
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FutureBuilder<bool>(
                      future: _chatService.isDatabaseConfigured(),
                      builder: (context, snapshot) {
                        final isConfigured = snapshot.data ?? false;
                        String suggestion;
                        
                        if (isDatabaseMode) {
                          if (isConfigured) {
                            suggestion = 'Try: "Show me all users" or "What tables are available?"';
                          } else {
                            suggestion = 'Click "Configure" to set up your database connection';
                          }
                        } else {
                          suggestion = 'Try: "Hello, how can you help me?"';
                        }
                        
                        return Text(
                          suggestion,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDatabaseMode && !isConfigured 
                                ? _colorScheme['warning'] 
                                : _colorScheme['textMuted'],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    final responsivePadding = ResponsiveHelper.getResponsivePaddingValue(context);
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: responsivePadding,
        vertical: 16.0,
      ),
      decoration: BoxDecoration(
        color: _colorScheme['surface'],
        border: Border(
          top: BorderSide(
            color: _colorScheme['border']!,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: _colorScheme['shadow']!,
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Stop button (when thinking)
          if (_isBotThinking)
            IconButton(
              icon: Icon(
                Icons.stop,
                color: _colorScheme['error'],
              ),
              onPressed: _stopProcessing,
            ),
          
          // Input field
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: _colorScheme['background'],
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _colorScheme['border']!,
                      width: 1,
                    ),
                  ),
                  child: RawKeyboardListener(
                    focusNode: FocusNode(),
                    onKey: (event) {
                      if (event is RawKeyDownEvent) {
                        if (event.logicalKey == LogicalKeyboardKey.enter && 
                            !event.isShiftPressed && 
                            !event.isControlPressed && 
                            !event.isAltPressed) {
                          // Send message on Enter (without Shift)
                          _sendMessage();
                        }
                      }
                    },
                    child: TextField(
                      controller: _textController,
                      enabled: !_isBotThinking,
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: isDatabaseMode 
                            ? 'Ask about your database... (Press Enter to send)'
                            : 'Type your message... (Press Enter to send)',
                        hintStyle: TextStyle(
                          color: _colorScheme['textMuted'],
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      style: TextStyle(
                        color: _colorScheme['text'],
                      ),
                      onSubmitted: (_) => _sendMessage(),
                      onTapOutside: (event) {
                        // Close keyboard when tapping outside
                        FocusScope.of(context).unfocus();
                      },
                      textInputAction: TextInputAction.send,
                      keyboardType: TextInputType.multiline,
                      textAlignVertical: TextAlignVertical.center,
                    ),
                  ),
                ),
                // Helper text
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    'Press Enter to send • Shift+Enter for new line',
                    style: TextStyle(
                      fontSize: 10,
                      color: _colorScheme['textMuted'],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(width: 8),
          
          // Send button
          AnimatedBuilder(
            animation: _sendBtnAnim,
            builder: (context, child) {
              return Transform.scale(
                scale: _sendBtnAnim.value,
                child: Container(
                  decoration: BoxDecoration(
                    color: _colorScheme['primary'],
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: _colorScheme['primary']!.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: _isBotThinking ? null : () {
                        _sendBtnAnim.forward().then((_) => _sendBtnAnim.reverse());
                        _sendMessage();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        child: Icon(
                          _isBotThinking ? Icons.hourglass_empty : Icons.send,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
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
}