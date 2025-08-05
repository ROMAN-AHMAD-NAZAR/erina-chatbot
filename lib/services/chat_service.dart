import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:io';

class ChatService {
  // --- Singleton Setup ---
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  // --- State Variables ---
  String? _baseUrl;
  String? _wsUrl;
  bool _isInitialized = false;
  WebSocketChannel? _channel;
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  Map<String, dynamic> _connectionInfo = {};
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  bool _isConnected = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;

  // --- Enhanced Public API ---

  /// A stream of messages received from the backend WebSocket.
  Stream<Map<String, dynamic>> get stream => _controller.stream;

  /// Check if currently connected to backend
  bool get isConnected => _isConnected;

  /// Get current backend URL
  String? get baseUrl => _baseUrl;

  /// Get WebSocket URL
  String? get wsUrl => _wsUrl;

  /// Check if the service is initialized
  bool get isInitialized => _isInitialized;

  // --- Enhanced Connection Management ---

  /// Establishes connection to the backend WebSocket with auto-reconnect
  Future<void> connect() async {
    debugPrint('🔌 Initiating connection to backend...');

    await _initializeBackendUrls();

    if (_wsUrl == null) {
      final errorMessage = {
        'error': 'Backend server not found. Please ensure FastAPI is running.',
        'suggestions': [
          'Start FastAPI with: uvicorn main:app --host 0.0.0.0 --port 8000',
          'Check if server is accessible from your network',
          'Verify firewall settings',
          'Restart the app and server'
        ],
        'type': 'connection_error',
        'timestamp': DateTime.now().toIso8601String(),
      };
      _controller.add(errorMessage);
      return;
    }

    await _connectWebSocket();
  }

  /// Internal WebSocket connection with retry logic
  Future<void> _connectWebSocket() async {
    try {
      await _disconnectWebSocket(); // Clean up existing connection

      debugPrint('🔌 Connecting to WebSocket: $_wsUrl/ws');
      _channel = WebSocketChannel.connect(Uri.parse('$_wsUrl/ws'));

      // Set up listeners with enhanced error handling
      _channel!.stream.listen(
        _handleWebSocketMessage,
        onError: _handleWebSocketError,
        onDone: _handleWebSocketClosed,
      );

      // Start heartbeat and reset reconnect attempts
      _startHeartbeat();
      _reconnectAttempts = 0;
      _isConnected = true;

      debugPrint('✅ WebSocket connected successfully');

      // Notify successful connection
      _controller.add({
        'type': 'connection_status',
        'connected': true,
        'message': 'Connected to backend server',
        'timestamp': DateTime.now().toIso8601String(),
      });

    } catch (e) {
      debugPrint('❌ Failed to connect WebSocket: $e');
      _isConnected = false;
      _handleConnectionFailure(e.toString());
    }
  }

  /// Handle incoming WebSocket messages
  void _handleWebSocketMessage(dynamic data) {
    _isConnected = true;
    try {
      final message = jsonDecode(data);
      debugPrint('📨 Received WebSocket message: ${message.toString().substring(0, message.toString().length > 200 ? 200 : message.toString().length)}...');

      // Add timestamp if not present
      if (!message.containsKey('timestamp')) {
        message['timestamp'] = DateTime.now().toIso8601String();
      }

      _controller.add(message);
    } catch (e) {
      debugPrint('❌ Error parsing WebSocket message: $e');
      _controller.add({
        'error': 'Invalid message format received from server',
        'suggestions': ['Check server response format', 'Contact support if issue persists'],
        'type': 'parse_error',
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }

  /// Handle WebSocket errors
  void _handleWebSocketError(dynamic error) {
    debugPrint('❌ WebSocket error: $error');
    _isConnected = false;

    _controller.add({
      'error': 'Connection error: ${error.toString()}',
      'suggestions': [
        'Check network connection',
        'Verify backend server is running',
        'Try reconnecting'
      ],
      'type': 'websocket_error',
      'timestamp': DateTime.now().toIso8601String(),
    });

    _scheduleReconnect();
  }

  /// Handle WebSocket connection closed
  void _handleWebSocketClosed() {
    debugPrint('🔌 WebSocket connection closed');
    _isConnected = false;

    _controller.add({
      'type': 'connection_status',
      'connected': false,
      'message': 'Connection lost. Attempting to reconnect...',
      'timestamp': DateTime.now().toIso8601String(),
    });

    _scheduleReconnect();
  }

  /// Handle connection failures with user-friendly messages
  void _handleConnectionFailure(String error) {
    String userMessage;
    List<String> suggestions;

    if (error.contains('SocketException') || error.contains('Connection refused')) {
      userMessage = 'Unable to connect to backend server';
      suggestions = [
        'Ensure FastAPI server is running',
        'Check network connectivity',
        'Verify server address and port',
        'Check firewall settings'
      ];
    } else if (error.contains('TimeoutException')) {
      userMessage = 'Connection timeout - server may be overloaded';
      suggestions = [
        'Wait a moment and try again',
        'Check network connection',
        'Verify server is responding'
      ];
    } else {
      userMessage = 'Connection failed: $error';
      suggestions = [
        'Check backend server status',
        'Verify network connection',
        'Try restarting the app'
      ];
    }

    _controller.add({
      'error': userMessage,
      'suggestions': suggestions,
      'type': 'connection_error',
      'timestamp': DateTime.now().toIso8601String(),
    });

    _scheduleReconnect();
  }

  /// Schedule reconnection attempts with exponential backoff
  void _scheduleReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      debugPrint('❌ Max reconnection attempts reached');
      _controller.add({
        'error': 'Unable to maintain connection to server',
        'suggestions': [
          'Check if backend server is running',
          'Verify network connection',
          'Try manually reconnecting',
          'Restart the application'
        ],
        'type': 'max_reconnect_exceeded',
        'timestamp': DateTime.now().toIso8601String(),
      });
      return;
    }

    _reconnectTimer?.cancel();
    final delay = Duration(seconds: (2 << _reconnectAttempts).clamp(2, 30));
    _reconnectAttempts++;

    debugPrint('🔄 Scheduling reconnect attempt $_reconnectAttempts in ${delay.inSeconds}s');

    _reconnectTimer = Timer(delay, () async {
      debugPrint('🔄 Attempting reconnect $_reconnectAttempts/$_maxReconnectAttempts');
      await _connectWebSocket();
    });
  }

  /// Start heartbeat to keep WebSocket connection alive
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_channel != null && _isConnected) {
        try {
          _channel!.sink.add(jsonEncode({
            'type': 'heartbeat',
            'timestamp': DateTime.now().toIso8601String(),
          }));
        } catch (e) {
          debugPrint('❌ Heartbeat failed: $e');
          _isConnected = false;
          timer.cancel();
          _scheduleReconnect();
        }
      } else {
        timer.cancel();
      }
    });
  }

  /// Disconnect WebSocket cleanly
  Future<void> _disconnectWebSocket() async {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();

    if (_channel != null) {
      try {
        await _channel!.sink.close();
      } catch (e) {
        debugPrint('⚠️ Error closing WebSocket: $e');
      }
      _channel = null;
    }
    _isConnected = false;
  }

  // --- Enhanced Backend URL Discovery ---

  /// Initialize backend URLs by discovering the FastAPI server
  Future<void> _initializeBackendUrls() async {
    if (_isInitialized) return;

    debugPrint('🔍 Discovering backend URLs...');

    // Try saved URLs first
    final prefs = await SharedPreferences.getInstance();
    final savedBaseUrl = prefs.getString('backend_base_url');
    final savedWsUrl = prefs.getString('backend_ws_url');

    if (savedBaseUrl != null && savedWsUrl != null) {
      debugPrint('📱 Testing saved backend URLs: $savedBaseUrl');
      if (await _testConnection(savedBaseUrl)) {
        _baseUrl = savedBaseUrl;
        _wsUrl = savedWsUrl;
        _isInitialized = true;
        debugPrint('✅ Using saved backend URLs: $savedBaseUrl');
        return;
      } else {
        debugPrint('⚠️ Saved URLs no longer valid, rediscovering...');
      }
    }

    // Define possible backend locations based on platform
    List<String> candidates = _getPlatformSpecificCandidates();

    // Test each candidate with timeout
    for (final candidate in candidates) {
      debugPrint('🧪 Testing connection to: $candidate');
      if (await _testConnection(candidate)) {
        _baseUrl = candidate;
        _wsUrl = candidate.replaceFirst('http', 'ws');

        // Save successful URLs
        await prefs.setString('backend_base_url', _baseUrl!);
        await prefs.setString('backend_ws_url', _wsUrl!);

        debugPrint('✅ Backend discovered at: $_baseUrl');
        _isInitialized = true;
        return;
      }
    }

    debugPrint('❌ No backend server found on any candidate URL');
    _setDefaultUrls();
    _isInitialized = true;
  }

  /// Get platform-specific candidate URLs
  List<String> _getPlatformSpecificCandidates() {
    if (kIsWeb) {
      return [
        'http://127.0.0.1:8000',
        'http://localhost:8000',
        'http://127.0.0.1:8001',
        'http://localhost:8001',
      ];
    } else if (Platform.isAndroid) {
      return [
        'http://10.0.2.2:8000', // Android emulator
        'http://localhost:8000',
        'http://127.0.0.1:8000',
        'http://192.168.1.100:8000', // Common local network ranges
        'http://192.168.0.100:8000',
        'http://192.168.1.1:8000',
        'http://192.168.0.1:8000',
      ];
    } else {
      return [
        'http://localhost:8000',
        'http://127.0.0.1:8000',
        'http://192.168.1.100:8000',
        'http://192.168.0.100:8000',
      ];
    }
  }

  /// Set default URLs when no backend is found
  void _setDefaultUrls() {
    if (kIsWeb) {
      _baseUrl = 'http://127.0.0.1:8000';
      _wsUrl = 'ws://127.0.0.1:8000';
    } else if (Platform.isAndroid) {
      _baseUrl = 'http://10.0.2.2:8000';
      _wsUrl = 'ws://10.0.2.2:8000';
    } else {
      _baseUrl = 'http://localhost:8000';
      _wsUrl = 'ws://localhost:8000';
    }
  }

  /// Test if a backend URL is accessible with enhanced error handling
  Future<bool> _testConnection(String url) async {
    try {
      debugPrint('🔍 Testing connection to: $url/health');

      final response = await http.get(
        Uri.parse('$url/health'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        try {
          final healthData = jsonDecode(response.body);
          debugPrint('✅ Health check successful: ${healthData['status']}');
          return true;
        } catch (e) {
          debugPrint('✅ Connection successful but health data malformed');
          return true; // Still consider it successful
        }
      }

      // Fallback to root endpoint
      debugPrint('🔍 Health failed, trying root endpoint: $url/');
      final rootResponse = await http.get(
        Uri.parse('$url/'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 3));

      final success = rootResponse.statusCode == 200;
      debugPrint('${success ? "✅" : "❌"} Root endpoint test: ${rootResponse.statusCode}');
      return success;

    } catch (e) {
      debugPrint('❌ Connection failed to $url: $e');
      return false;
    }
  }

  // --- Enhanced Database Configuration Management ---

  /// Get database configuration from SharedPreferences with validation
  Future<Map<String, dynamic>?> _getDbConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final dbType = prefs.getString('db_type') ?? '';
      final host = prefs.getString('db_host') ?? '';
      final port = prefs.getInt('db_port') ?? 0;
      final database = prefs.getString('db_name') ?? '';
      final username = prefs.getString('db_username') ?? '';
      final password = prefs.getString('db_password') ?? '';
      final useSsl = prefs.getBool('db_use_ssl') ?? false;
      final timeout = prefs.getInt('db_timeout') ?? 30;

      debugPrint('🔍 Loading database config from SharedPreferences:');
      debugPrint('  - db_type: $dbType');
      debugPrint('  - host: $host');
      debugPrint('  - port: $port');
      debugPrint('  - database: $database');
      debugPrint('  - username: $username');
      debugPrint('  - password: ${password.isNotEmpty ? "[HIDDEN]" : "empty"}');
      debugPrint('  - use_ssl: $useSsl');
      debugPrint('  - timeout: $timeout');

      // Enhanced validation based on database type
      if (dbType.isEmpty) {
        debugPrint('❌ Database type not configured');
        return null;
      }

      if (dbType.toLowerCase() == 'sqlite') {
        // SQLite only needs database file path
        if (database.isEmpty) {
          debugPrint('❌ SQLite database file path is required');
          return null;
        }
      } else {
        // Server-based databases need full credentials
        if (database.isEmpty || username.isEmpty || password.isEmpty || host.isEmpty || port == 0) {
          debugPrint('❌ Server database configuration incomplete');
          debugPrint('  Missing: ${[
            if (database.isEmpty) 'database',
            if (username.isEmpty) 'username',
            if (password.isEmpty) 'password',
            if (host.isEmpty) 'host',
            if (port == 0) 'port'
          ].join(', ')}');
          return null;
        }
      }

      // Return configuration in backend-compatible format
      final config = {
        'db_type': dbType.toLowerCase(),
        'host': host,
        'port': port,
        'dbname': database,
        'user': username,
        'password': password,
        'use_ssl': useSsl,
        'timeout_seconds': timeout,
      };

      debugPrint('✅ Database configuration validated and loaded');
      return config;
    } catch (e) {
      debugPrint('❌ Failed to get database config: $e');
      return null;
    }
  }

  /// Validate database configuration before use
  bool _validateDbConfig(Map<String, dynamic> config) {
    final dbType = config['db_type']?.toString().toLowerCase() ?? '';

    if (dbType.isEmpty) return false;

    if (dbType == 'sqlite') {
      return config['dbname']?.toString().isNotEmpty == true;
    }

    // Server-based databases
    return config['host']?.toString().isNotEmpty == true &&
        config['port'] != null &&
        config['port'] > 0 &&
        config['dbname']?.toString().isNotEmpty == true &&
        config['user']?.toString().isNotEmpty == true &&
        config['password']?.toString().isNotEmpty == true;
  }

  /// Check if database is properly configured
  Future<bool> isDatabaseConfigured() async {
    final config = await _getDbConfig();
    return config != null && _validateDbConfig(config);
  }

  /// Get database connection information
  Future<Map<String, dynamic>?> getDatabaseConnectionInfo() async {
    try {
      final dbConfig = await _getDbConfig();
      if (dbConfig == null) {
        return null;
      }

      if (_baseUrl == null) {
        await _initializeBackendUrls();
      }

      if (_baseUrl == null) {
        return null;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/get-db-connection-info'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'db_config': dbConfig}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData;
      } else {
        debugPrint('❌ Failed to get database connection info: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error getting database connection info: $e');
      return null;
    }
  }

  /// Save database configuration with validation
  Future<bool> saveDbConfig(Map<String, dynamic> config) async {
    try {
      if (!_validateDbConfig(config)) {
        debugPrint('❌ Invalid database configuration provided');
        return false;
      }

      final prefs = await SharedPreferences.getInstance();

      // Save individual fields for better compatibility
      await prefs.setString('db_type', config['db_type']?.toString() ?? '');
      await prefs.setString('db_host', config['host']?.toString() ?? '');
      await prefs.setInt('db_port', config['port'] ?? 0);
      await prefs.setString('db_name', config['dbname']?.toString() ?? '');
      await prefs.setString('db_username', config['user']?.toString() ?? '');
      await prefs.setString('db_password', config['password']?.toString() ?? '');
      await prefs.setBool('db_use_ssl', config['use_ssl'] ?? false);
      await prefs.setInt('db_timeout', config['timeout_seconds'] ?? 30);

      debugPrint('✅ Database configuration saved successfully');
      return true;
    } catch (e) {
      debugPrint('❌ Failed to save database config: $e');
      return false;
    }
  }

  // --- Enhanced Message Sending ---

  /// Send a message via WebSocket with automatic fallback to HTTP
  Future<void> sendMessage(String message, String conversationId, {String mode = 'general'}) async {
    if (_channel == null || !_isConnected) {
      debugPrint('⚠️ WebSocket not connected, attempting HTTP fallback');
      await _sendMessageViaHttp(message, mode, conversationId);
      return;
    }

    try {
      final messageData = <String, dynamic>{
        'type': 'chat_message',
        'message': message,
        'mode': mode,
        'conversation_id': conversationId,
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Add database config for database mode
      if (mode == 'database') {
        final dbConfig = await _getDbConfig();
        if (dbConfig != null) {
          messageData['db_config'] = dbConfig;
        } else {
          _controller.add({
            'error': 'Database not configured. Please set up your database connection first.',
            'suggestions': [
              'Go to Settings → Database Connection',
              'Configure your database credentials',
              'Test the connection before querying'
            ],
            'type': 'configuration_error',
            'timestamp': DateTime.now().toIso8601String(),
          });
          return;
        }
      }

      _channel!.sink.add(jsonEncode(messageData));
      debugPrint('📤 Sent WebSocket message: ${message.substring(0, message.length > 50 ? 50 : message.length)}...');
    } catch (e) {
      debugPrint('❌ Failed to send WebSocket message: $e');
      await _sendMessageViaHttp(message, mode, conversationId);
    }
  }

  /// Send message via HTTP as fallback
  Future<void> _sendMessageViaHttp(String message, String mode, String conversationId) async {
    try {
      await _initializeBackendUrls();

      if (_baseUrl == null) {
        _controller.add({
          'error': 'Backend server not available',
          'suggestions': ['Ensure FastAPI server is running', 'Check network connection'],
          'type': 'backend_unavailable',
          'timestamp': DateTime.now().toIso8601String(),
        });
        return;
      }

      final requestBody = <String, dynamic>{
        'message': message,
        'mode': mode,
        'conversation_id': conversationId,
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Add database config for database mode
      if (mode == 'database') {
        final dbConfig = await _getDbConfig();
        if (dbConfig != null) {
          requestBody['db_config'] = dbConfig;
        } else {
          _controller.add({
            'error': 'Database not configured. Please set up your database connection first.',
            'suggestions': [
              'Go to Settings → Database Connection',
              'Configure your database credentials',
              'Test the connection before querying'
            ],
            'type': 'configuration_error',
            'timestamp': DateTime.now().toIso8601String(),
          });
          return;
        }
      }

      debugPrint('📤 Sending HTTP request to: $_baseUrl/chat');

      final response = await http.post(
        Uri.parse('$_baseUrl/chat'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final messageStr = responseData['message']?.toString() ?? '';
        final truncatedMessage = messageStr.length > 100 ? messageStr.substring(0, 100) : messageStr;
        debugPrint('📥 Received HTTP response: $truncatedMessage...');
        _controller.add(responseData);
      } else {
        throw HttpException('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ HTTP fallback failed: $e');
      _controller.add({
        'error': 'Unable to send message: $e',
        'suggestions': ['Check backend server status', 'Verify network connection'],
        'type': 'http_error',
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }

  /// Send general chat message
  Future<void> sendGeneralMessage(String message) async {
    await sendMessage(message, 'default', mode: 'general');
  }

  /// Send database query message
  Future<void> queryDatabaseAgent(String message, {Map<String, dynamic>? dbConfig}) async {
    // Use provided config or get from preferences
    if (dbConfig != null) {
      // Temporarily save the provided config
      await saveDbConfig(dbConfig);
    }

    await sendMessage(message, 'default', mode: 'database');
  }

  /// Stop any ongoing processing
  Future<void> stopProcessing() async {
    if (_channel != null && _isConnected) {
      try {
        final stopData = {
          'type': 'stop_processing',
          'timestamp': DateTime.now().toIso8601String(),
        };
        _channel!.sink.add(jsonEncode(stopData));
        debugPrint('🛑 Stop processing command sent');
      } catch (e) {
        debugPrint('❌ Failed to send stop command: $e');
      }
    }
  }

  // --- Enhanced Connection Testing ---

  /// Test backend connection with detailed results
  Future<bool> testBackendConnection() async {
    try {
      await _initializeBackendUrls();

      if (_baseUrl == null) {
        debugPrint('❌ Backend URL not initialized');
        return false;
      }

      debugPrint('🔍 Testing backend connection to: $_baseUrl/health');

      final response = await http.get(
        Uri.parse('$_baseUrl/health'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      final success = response.statusCode == 200;
      debugPrint('${success ? "✅" : "❌"} Backend connection test: ${response.statusCode}');

      if (success) {
        try {
          final healthData = jsonDecode(response.body);
          debugPrint('📊 Backend health: ${healthData['status']}, Version: ${healthData['version']}');
        } catch (e) {
          debugPrint('⚠️ Could not parse health data: $e');
        }
      }

      return success;
    } catch (e) {
      debugPrint('❌ Backend connection test failed: $e');
      return false;
    }
  }

  /// Test database connection with real validation
  Future<Map<String, dynamic>> testDatabaseConnection([Map<String, dynamic>? customConfig]) async {
    if (_baseUrl == null) {
      return {
        'success': false,
        'message': 'Backend server not connected. Please ensure FastAPI is running.',
        'error_type': 'backend_not_connected'
      };
    }

    try {
      final dbConfig = customConfig ?? await _getDbConfig();
      if (dbConfig == null) {
        return {
          'success': false,
          'message': 'Database configuration not found. Please configure your database connection first.',
          'error_type': 'config_not_found'
        };
      }

      if (!_validateDbConfig(dbConfig)) {
        return {
          'success': false,
          'message': 'Database configuration is invalid. Please check all required fields.',
          'error_type': 'config_invalid'
        };
      }

      debugPrint('🧪 Testing database connection via backend...');
      debugPrint('   Config: ${dbConfig['db_type']}://${dbConfig['user']}@${dbConfig['host']}:${dbConfig['port']}/${dbConfig['dbname']}');

      final response = await http.post(
        Uri.parse('$_baseUrl/test-db-connection'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(dbConfig),
      ).timeout(const Duration(seconds: 30));

      debugPrint('📥 Database test response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final success = responseData['success'] ?? false;

        debugPrint('${success ? "✅" : "❌"} Database test result: ${responseData['message']}');

        return {
          'success': success,
          'message': responseData['message'] ?? 'Database connection test completed',
          'details': responseData['details'],
          'error_type': responseData['error_type'],
        };
      } else {
        String errorMessage = 'Database connection test failed';
        try {
          final errorData = jsonDecode(response.body);
          errorMessage = errorData['message'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Connection test failed with HTTP ${response.statusCode}';
        }

        return {
          'success': false,
          'message': errorMessage,
          'error_type': 'http_error'
        };
      }
    } catch (e) {
      debugPrint('❌ Database test exception: $e');

      String userFriendlyError;
      String errorType;

      if (e is TimeoutException) {
        userFriendlyError = 'Database connection test timed out. The server may be overloaded or the database server may be unreachable.';
        errorType = 'timeout_error';
      } else if (e is SocketException) {
        userFriendlyError = 'Network connection failed. Please check your internet connection and backend server status.';
        errorType = 'network_error';
      } else if (e is FormatException) {
        userFriendlyError = 'Invalid response from backend server. Please check server logs.';
        errorType = 'format_error';
      } else {
        userFriendlyError = 'Database connection test failed: ${e.toString()}';
        errorType = 'unknown_error';
      }

      return {
        'success': false,
        'message': userFriendlyError,
        'error_type': errorType
      };
    }
  }

  // --- Enhanced Connection Info ---

  /// Get comprehensive connection status information
  Future<Map<String, dynamic>> getConnectionInfo() async {
    await _initializeBackendUrls();

    final backendReachable = await testBackendConnection();
    final databaseConfigured = await isDatabaseConfigured();

    // Get platform info
    String platform;
    if (kIsWeb) {
      platform = 'web';
    } else if (Platform.isAndroid) {
      platform = 'android';
    } else if (Platform.isIOS) {
      platform = 'ios';
    } else {
      platform = 'desktop';
    }

    return {
      'isConnected': backendReachable,
      'baseUrl': _baseUrl ?? 'Not configured',
      'wsUrl': _wsUrl ?? 'Not configured',
      'platform': platform,
      'isInitialized': _isInitialized,
      'websocketConnected': _isConnected,
      'databaseConfigured': databaseConfigured,
      'reconnectAttempts': _reconnectAttempts,
      'maxReconnectAttempts': _maxReconnectAttempts,
      'message': backendReachable
          ? 'Connected to backend successfully'
          : 'Backend not reachable. Make sure FastAPI is running on ${_baseUrl ?? 'localhost:8000'}',
      'suggestions': backendReachable ? [] : [
        'Start FastAPI with: uvicorn main:app --host 0.0.0.0 --port 8000',
        'Check if server is accessible from your network',
        'Verify firewall settings',
        'Try restarting both app and server'
      ],
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  // --- Enhanced URL Management ---

  /// Test a specific backend URL manually
  Future<bool> testSpecificBackendUrl(String url) async {
    try {
      debugPrint('🔍 Manually testing backend URL: $url');

      final response = await http.get(
        Uri.parse('$url/health'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      final success = response.statusCode == 200;
      debugPrint('${success ? "✅" : "❌"} Manual test result for $url: ${response.statusCode}');

      if (success) {
        // If successful, save this as the current backend URL
        await setBackendUrl(url);

        // Notify about successful connection
        _controller.add({
          'type': 'backend_discovered',
          'message': 'Successfully connected to backend at $url',
          'url': url,
          'timestamp': DateTime.now().toIso8601String(),
        });
      }

      return success;
    } catch (e) {
      debugPrint('❌ Manual test failed for $url: $e');
      return false;
    }
  }

  /// Set backend URL and save to preferences
  Future<void> setBackendUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = url;
    _wsUrl = url.replaceFirst('http', 'ws');

    await prefs.setString('backend_base_url', _baseUrl!);
    await prefs.setString('backend_ws_url', _wsUrl!);

    _isInitialized = true;
    debugPrint('✅ Backend URL set to: $_baseUrl');
  }

  /// Reset saved backend URL for rediscovery
  Future<void> resetSavedBackendUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('backend_base_url');
    await prefs.remove('backend_ws_url');

    _baseUrl = null;
    _wsUrl = null;
    _isInitialized = false;
    _reconnectAttempts = 0;

    await _disconnectWebSocket();

    debugPrint('🔄 Backend URLs reset, will rediscover on next connection');

    _controller.add({
      'type': 'backend_reset',
      'message': 'Backend discovery reset. Ready to rediscover server.',
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  /// Manually set backend URLs (for testing or custom configurations)
  void setBackendUrls(String baseUrl, String wsUrl) {
    _baseUrl = baseUrl;
    _wsUrl = wsUrl;
    _isInitialized = true;
    debugPrint('🔧 Backend URLs manually set: $_baseUrl');
  }

  // --- Enhanced Status and Debug Info ---

  /// Get detailed connection status information
  Map<String, dynamic> getConnectionStatus() {
    return {
      'is_connected': _isConnected,
      'base_url': _baseUrl,
      'ws_url': _wsUrl,
      'is_initialized': _isInitialized,
      'has_channel': _channel != null,
      'reconnect_attempts': _reconnectAttempts,
      'max_reconnect_attempts': _maxReconnectAttempts,
      'has_heartbeat': _heartbeatTimer?.isActive ?? false,
      'has_reconnect_timer': _reconnectTimer?.isActive ?? false,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Get backend server information
  Future<Map<String, dynamic>?> getBackendInfo() async {
    try {
      if (_baseUrl == null) return null;

      final response = await http.get(
        Uri.parse('$_baseUrl/health'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('❌ Failed to get backend info: $e');
    }
    return null;
  }

  /// Get supported database types from backend
  Future<Map<String, dynamic>?> getSupportedDatabases() async {
    try {
      if (_baseUrl == null) return null;

      final response = await http.get(
        Uri.parse('$_baseUrl/supported-databases'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('❌ Failed to get supported databases: $e');
    }
    return null;
  }

  // --- Enhanced Cleanup and Reset ---

  /// Disconnect and clean up all resources
  Future<void> disconnect() async {
    debugPrint('🔌 Disconnecting ChatService...');

    await _disconnectWebSocket();
    _reconnectTimer?.cancel();
    _isInitialized = false;
    _reconnectAttempts = 0;

    _controller.add({
      'type': 'disconnected',
      'message': 'Disconnected from backend server',
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  /// Reset the service to initial state
  Future<void> reset() async {
    debugPrint('🔄 Resetting ChatService to initial state...');

    await disconnect();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('backend_base_url');
    await prefs.remove('backend_ws_url');
    // Note: We don't remove database config as user might want to keep it

    _baseUrl = null;
    _wsUrl = null;
    _isInitialized = false;
    _connectionInfo.clear();
    _reconnectAttempts = 0;

    debugPrint('✅ ChatService reset completed');

    _controller.add({
      'type': 'service_reset',
      'message': 'Service reset to initial state. Ready for new connections.',
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  /// Clear database configuration
  Future<void> clearDatabaseConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('db_type');
      await prefs.remove('db_host');
      await prefs.remove('db_port');
      await prefs.remove('db_name');
      await prefs.remove('db_username');
      await prefs.remove('db_password');
      await prefs.remove('db_use_ssl');
      await prefs.remove('db_timeout');

      debugPrint('✅ Database configuration cleared');

      _controller.add({
        'type': 'database_config_cleared',
        'message': 'Database configuration has been cleared',
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('❌ Failed to clear database config: $e');
    }
  }

  /// Dispose of the service (call when app is closing)
  void dispose() {
    debugPrint('🗑️ Disposing ChatService...');
    disconnect();
    _controller.close();
  }

  // --- Enhanced Error Handling and Recovery ---

  /// Force reconnection attempt
  Future<void> forceReconnect() async {
    debugPrint('🔄 Forcing reconnection...');

    _reconnectAttempts = 0; // Reset attempts
    await _disconnectWebSocket();
    await _initializeBackendUrls();
    await _connectWebSocket();
  }

  /// Handle app lifecycle changes
  void onAppLifecycleStateChanged(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('📱 App resumed, checking connection...');
        if (!_isConnected && _isInitialized) {
          forceReconnect();
        }
        break;
      case AppLifecycleState.paused:
        debugPrint('📱 App paused, maintaining connection...');
        break;
      case AppLifecycleState.detached:
        debugPrint('📱 App detached, disconnecting...');
        disconnect();
        break;
      default:
        break;
    }
  }

  // --- Legacy Compatibility Methods (for backward compatibility) ---

  /// Legacy method for sending HTTP requests directly
  @deprecated
  Future<Map<String, dynamic>> _sendToPythonBackend(String message, String mode, {Map<String, dynamic>? dbConfig}) async {
    debugPrint('⚠️ Using deprecated _sendToPythonBackend method. Consider using sendMessage instead.');

    try {
      await _sendMessageViaHttp(message, mode, 'default');

      // Return a simulated response for compatibility
      return {
        'message': 'Message sent via HTTP fallback',
        'mode': mode,
        'timestamp': DateTime.now().toIso8601String(),
        'note': 'This is a compatibility response. Check the stream for actual backend response.',
      };
    } catch (e) {
      return {
        'message': _generateSimulatedLLMResponse(message, mode),
        'mode': mode,
        'timestamp': DateTime.now().toIso8601String(),
        'error': true,
        'note': 'Backend not available. Using simulated response.',
      };
    }
  }

  /// Generate simulated LLM response when backend is unavailable (enhanced)
  String _generateSimulatedLLMResponse(String userMessage, String mode) {
    final message = userMessage.toLowerCase();

    if (mode == 'database') {
      if (message.contains('table') || message.contains('schema')) {
        return 'I can help you explore your database schema and tables. Common commands I support include:\n\n'
            '• "Show me all tables" - Lists all tables in your database\n'
            '• "Describe table [name]" - Shows table structure\n'
            '• "What columns does [table] have?" - Shows column information\n'
            '• "Count rows in [table]" - Shows row counts\n\n'
            'Note: This is a simulated response. For full database functionality, please ensure your Python backend (FastAPI) is running and connected.\n\n'
            'Start the backend with: uvicorn main:app --host 0.0.0.0 --port 8000';
      } else if (message.contains('select') || message.contains('query')) {
        return 'I can help you write and execute SQL queries! I support:\n\n'
            '• Complex SELECT statements with joins\n'
            '• Filtering, sorting, and grouping data\n'
            '• Aggregations and analytical queries\n'
            '• Data analysis and reporting\n\n'
            'Example queries you can ask:\n'
            '• "Show me sales data from last month"\n'
            '• "Find customers who bought more than 5 items"\n'
            '• "Generate a sales report by region"\n\n'
            'Note: This is a simulated response. Connect to your actual database by starting the Python backend server.';
      } else {
        return 'I\'m your database assistant! I can help you with:\n\n'
            '🔍 **Query & Analysis**: Write SQL queries, analyze data patterns\n'
            '📊 **Reporting**: Generate reports, summaries, and insights\n'
            '🗂️ **Schema Exploration**: Understand your database structure\n'
            '📈 **Data Visualization**: Create charts and graphs from your data\n\n'
            'What would you like to explore in your database?\n\n'
            '⚠️ **Note**: This is a simulated response. For full database functionality:\n'
            '1. Start the Python backend: `uvicorn main:app --host 0.0.0.0 --port 8000`\n'
            '2. Configure your database connection in Settings\n'
            '3. Test the connection to ensure everything works';
      }
    }

    // Enhanced general chat responses
    if (message.contains('hello') || message.contains('hi') || message.contains('hey')) {
      return 'Hello! 👋 I\'m your AI assistant, ready to help you with various tasks.\n\n'
          'I can assist with:\n'
          '• **General Questions**: Information, explanations, problem-solving\n'
          '• **Database Queries**: When connected to your database\n'
          '• **Analysis & Writing**: Research, content creation, analysis\n'
          '• **Learning**: Explanations, tutorials, concept clarification\n\n'
          'What would you like to work on together?\n\n'
          '💡 **Tip**: For database functionality, make sure the Python backend is running!';
    } else if (message.contains('help') || message.contains('what can you do')) {
      return '🤖 **I\'m here to help with a wide range of tasks!**\n\n'
          '**General Assistance:**\n'
          '• Answer questions on any topic\n'
          '• Explain complex concepts simply\n'
          '• Help with research and analysis\n'
          '• Assist with writing and editing\n'
          '• Problem-solving and brainstorming\n\n'
          '**Database Mode** (when backend is connected):\n'
          '• Query your databases with natural language\n'
          '• Generate reports and analytics\n'
          '• Explore database schemas\n'
          '• Create data visualizations\n\n'
          '**To enable full functionality:**\n'
          '1. Start Python backend: `uvicorn main:app --host 0.0.0.0 --port 8000`\n'
          '2. Configure database connection in Settings\n\n'
          'What specific area would you like help with?';
    } else if (message.contains('backend') || message.contains('server') || message.contains('connect')) {
      return '🔧 **Backend Connection Help**\n\n'
          '**Current Status**: Backend not connected (using simulated responses)\n\n'
          '**To connect the backend:**\n'
          '1. **Start FastAPI server**: `uvicorn main:app --host 0.0.0.0 --port 8000`\n'
          '2. **Check network**: Ensure both devices are on same WiFi\n'
          '3. **Test connection**: Use the connection test in Settings\n'
          '4. **Configure database**: Set up your database credentials\n\n'
          '**Platform-specific notes:**\n'
          '• **Mobile**: Use your computer\'s IP address\n'
          '• **Web**: Use localhost or 127.0.0.1\n'
          '• **Firewall**: Ensure port 8000 is open\n\n'
          'Need help with any specific step?';
    } else if (message.contains('error') || message.contains('problem') || message.contains('issue')) {
      return '🔍 **Troubleshooting Assistant**\n\n'
          'I can help you resolve issues! Common problems and solutions:\n\n'
          '**Connection Issues:**\n'
          '• Backend not running → Start with `uvicorn main:app --host 0.0.0.0 --port 8000`\n'
          '• Network problems → Check WiFi, firewall settings\n'
          '• Wrong URL → Try localhost, 127.0.0.1, or your computer\'s IP\n\n'
          '**Database Issues:**\n'
          '• Invalid credentials → Double-check username/password\n'
          '• Database not found → Verify database name exists\n'
          '• Connection timeout → Check database server status\n\n'
          'What specific error are you encountering? Please describe the issue and I\'ll help you solve it!';
    } else {
      // More intelligent contextual responses
      return 'I understand you\'re asking about "$userMessage". This is definitely something I can help with!\n\n'
          'I\'d be happy to provide detailed information and assistance. Could you tell me:\n'
          '• What specific aspect interests you most?\n'
          '• Are you looking for an explanation, example, or solution?\n'
          '• Is this for learning, work, or a specific project?\n\n'
          'The more context you provide, the better I can tailor my response to your needs.\n\n'
          '⚠️ **Note**: This appears to be a simulated response because the backend server isn\'t connected. For full AI capabilities, please start the Python backend server.';
    }
  }
}