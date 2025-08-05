// lib/services/dart_backend_service.dart

import 'dart:convert';
import 'dart:io';
import 'dart:async';

import 'package:flutter/foundation.dart';

class DartBackendService {
  static final DartBackendService _instance = DartBackendService._internal();
  factory DartBackendService() => _instance;
  DartBackendService._internal();

  bool _isRunning = false;
  HttpServer? _server;
  final StreamController<String> _logController = StreamController<String>.broadcast();
  Stream<String> get logs => _logController.stream;
  
  // WebSocket connections
  final List<WebSocket> _webSocketConnections = [];

  // Start the embedded backend server
  Future<bool> startBackend() async {
    if (_isRunning) {
      _logController.add('Backend is already running');
      return true;
    }

    try {
      _logController.add('🚀 Starting embedded Dart backend server...');
      
      // For web platform, we need to handle it differently
      if (kIsWeb) {
        _logController.add('🌐 Running on web platform - using simulated backend');
        _isRunning = true;
        _logController.add('✅ Web backend simulation started');
        _logController.add('🌐 Backend available at: http://localhost:8000');
        return true;
      }
      
      // Start HTTP server for mobile/desktop
      _logController.add('🔧 Binding server to InternetAddress.anyIPv4:8000...');
      _server = await HttpServer.bind(InternetAddress.anyIPv4, 8000);
      _isRunning = true;
      
      _logController.add('✅ Backend server started on port 8000');
      _logController.add('🌐 Backend available at: http://localhost:8000');
      _logController.add('🔧 Server address: ${_server!.address}');
      _logController.add('🔧 Server port: ${_server!.port}');
      
      // Handle incoming requests
      _server!.listen((HttpRequest request) {
        _handleRequest(request);
      });

      _logController.add('✅ Server is now listening for requests');
      return true;
    } catch (e) {
      _logController.add('❌ Error starting backend: $e');
      _logController.add('❌ Error type: ${e.runtimeType}');
      return false;
    }
  }

  // Simulate HTTP request handling for web platform
  Future<Map<String, dynamic>> simulateHttpRequest(String path, {Map<String, dynamic>? body}) async {
    if (!_isRunning) {
      throw Exception('Backend not running');
    }

    _logController.add('🌐 Simulating HTTP request: $path');
    
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 100));
    
    switch (path) {
      case '/health':
        return {
          'status': 'healthy',
          'timestamp': DateTime.now().toIso8601String(),
          'platform': 'web',
        };
      case '/test':
        return {
          'message': 'Server is running!',
          'timestamp': DateTime.now().toIso8601String(),
          'websocket_support': true,
          'endpoints': ['/health', '/test', '/ws', '/test-db-connection', '/query-database'],
        };
      case '/test-db-connection':
        return {
          'success': true,
          'message': 'Database connection successful (simulated)',
          'data': {
            'connection_type': body?['db_type'] ?? 'postgresql',
            'host': body?['host'] ?? 'localhost',
            'port': body?['port'] ?? 5432,
            'database': body?['dbname'] ?? 'test',
          }
        };
      case '/query-database':
        return {
          'success': true,
          'message': 'Query executed successfully (simulated)',
          'data': {
            'answer': 'This is a simulated response from the web backend. The question was: "${body?['question'] ?? ''}"',
            'ui_component': {
              'component_type': 'text',
              'content': 'Simulated database query result',
            }
          }
        };
      default:
        return {
          'error': 'Not found',
          'path': path,
        };
    }
  }

  // Stop the backend server
  Future<void> stopBackend() async {
    // Close all WebSocket connections
    for (final ws in _webSocketConnections) {
      await ws.close();
    }
    _webSocketConnections.clear();
    
    if (_server != null) {
      await _server!.close();
      _server = null;
      _isRunning = false;
      _logController.add('Backend server stopped');
    }
  }

  bool get isRunning => _isRunning;

  // Handle HTTP requests
  void _handleRequest(HttpRequest request) {
    final path = request.uri.path;
    final method = request.method;

    _logController.add('Received $method request: $path');

    // Set CORS headers
    request.response.headers.add('Access-Control-Allow-Origin', '*');
    request.response.headers.add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    request.response.headers.add('Access-Control-Allow-Headers', 'Content-Type');

    if (method == 'OPTIONS') {
      request.response.statusCode = 200;
      request.response.close();
      return;
    }

    switch (path) {
      case '/health':
        _handleHealthCheck(request);
        break;
      case '/test':
        _handleTestEndpoint(request);
        break;
      case '/test-db-connection':
        _handleTestDbConnection(request);
        break;
      case '/query-database':
        _handleQueryDatabase(request);
        break;
      case '/ws':
        _handleWebSocketUpgrade(request);
        break;
      default:
        _handleNotFound(request);
    }
  }

  // Handle WebSocket upgrade
  void _handleWebSocketUpgrade(HttpRequest request) {
    _logController.add('🔌 Attempting WebSocket upgrade for: ${request.uri.path}');
    _logController.add('🔌 Request headers: ${request.headers}');
    
    try {
      WebSocketTransformer.upgrade(request).then((WebSocket webSocket) {
        _logController.add('✅ WebSocket connection established successfully');
        _webSocketConnections.add(webSocket);
        
        // Handle WebSocket messages
        webSocket.listen(
          (data) {
            _handleWebSocketMessage(webSocket, data);
          },
          onError: (error) {
            _logController.add('❌ WebSocket error: $error');
            _webSocketConnections.remove(webSocket);
          },
          onDone: () {
            _logController.add('🔌 WebSocket connection closed');
            _webSocketConnections.remove(webSocket);
          },
        );
      }).catchError((error) {
        _logController.add('❌ WebSocket upgrade failed: $error');
        _logController.add('❌ Error type: ${error.runtimeType}');
        
        // Send error response to client
        request.response
          ..statusCode = 500
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'error': 'WebSocket upgrade failed',
            'details': error.toString(),
          }))
          ..close();
      });
    } catch (e) {
      _logController.add('❌ Exception during WebSocket upgrade: $e');
      request.response
        ..statusCode = 500
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'error': 'WebSocket upgrade exception',
          'details': e.toString(),
        }))
        ..close();
    }
  }

  // Handle WebSocket messages
  void _handleWebSocketMessage(WebSocket webSocket, dynamic data) {
    try {
      final message = jsonDecode(data.toString());
      _logController.add('📨 Received WebSocket message: $message');
      
      // Process the message and generate response
      final response = _processChatMessage(message);
      
      // Send response back to client
      webSocket.add(jsonEncode(response));
      _logController.add('📤 Sent WebSocket response: $response');
      
    } catch (e) {
      _logController.add('❌ Error processing WebSocket message: $e');
      webSocket.add(jsonEncode({
        'error': 'Invalid message format',
        'suggestions': ['Check message format']
      }));
    }
  }

  // Process chat messages
  Map<String, dynamic> _processChatMessage(Map<String, dynamic> message) {
    final userMessage = message['message'] ?? '';
    final mode = message['mode'] ?? 'general';
    
    _logController.add('💬 Processing message: "$userMessage" in $mode mode');
    
    // Simple chatbot logic
    String response;
    if (mode == 'database') {
      response = _generateDatabaseResponse(userMessage);
    } else {
      response = _generateGeneralResponse(userMessage);
    }
    
    return {
      'message': response,
      'mode': mode,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  // Generate general chat response
  String _generateGeneralResponse(String userMessage) {
    // This should connect to the Python backend with LLM
    // For now, return a placeholder
    return 'This is a placeholder response. For full LLM functionality, please run the Python backend server with OpenAI API key configured.';
  }

  // Generate database response
  String _generateDatabaseResponse(String userMessage) {
    // This should connect to the Python backend with database agent
    // For now, return a placeholder
    return 'This is a placeholder response. For full database functionality, please run the Python backend server with database configuration.';
  }

  // Health check endpoint
  void _handleHealthCheck(HttpRequest request) {
    final response = {
      'status': 'healthy',
      'timestamp': DateTime.now().toIso8601String(),
      'platform': kIsWeb ? 'web' : (Platform.isAndroid ? 'android' : 'ios'),
    };

    request.response
      ..statusCode = 200
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(response))
      ..close();
  }

  // Test endpoint
  void _handleTestEndpoint(HttpRequest request) {
    final response = {
      'message': 'Server is running!',
      'timestamp': DateTime.now().toIso8601String(),
      'websocket_support': true,
      'endpoints': ['/health', '/test', '/ws', '/test-db-connection', '/query-database'],
    };

    request.response
      ..statusCode = 200
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(response))
      ..close();
  }

  // Test database connection
  void _handleTestDbConnection(HttpRequest request) async {
    try {
      final body = await utf8.decodeStream(request);
      final data = jsonDecode(body);

      // Simulate database connection test
      await Future.delayed(const Duration(seconds: 1));

      final response = {
        'success': true,
        'message': 'Database connection successful',
        'data': {
          'connection_type': data['db_type'] ?? 'postgresql',
          'host': data['host'] ?? 'localhost',
          'port': data['port'] ?? 5432,
          'database': data['dbname'] ?? 'test',
        }
      };

      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(response))
        ..close();
    } catch (e) {
      request.response
        ..statusCode = 500
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'success': false,
          'message': 'Database connection failed: $e',
        }))
        ..close();
    }
  }

  // Query database with AI
  void _handleQueryDatabase(HttpRequest request) async {
    try {
      final body = await utf8.decodeStream(request);
      final data = jsonDecode(body);

      final question = data['question'] ?? '';
      final dbConfig = data['db_config'] ?? {};

      // Simulate AI processing
      await Future.delayed(const Duration(seconds: 2));

      final response = {
        'success': true,
        'message': 'Query executed successfully',
        'data': {
          'answer': 'This is a simulated response from the embedded backend. The question was: "$question"',
          'ui_component': {
            'component_type': 'text',
            'content': 'Simulated database query result',
          }
        }
      };

      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(response))
        ..close();
    } catch (e) {
      request.response
        ..statusCode = 500
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'success': false,
          'message': 'Query failed: $e',
        }))
        ..close();
    }
  }

  // Handle 404
  void _handleNotFound(HttpRequest request) {
    request.response
      ..statusCode = 404
      ..headers.contentType = ContentType.json
      ..write(jsonEncode({
        'error': 'Not found',
        'path': request.uri.path,
      }))
      ..close();
  }

  void dispose() {
    stopBackend();
    _logController.close();
  }
} 