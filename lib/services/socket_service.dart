// lib/services/socket_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:developer';

class SocketService {
  String get _serverUrl => kIsWeb ? 'ws://localhost:8000/ws' : 'ws://10.0.2.2:8000/ws';

  WebSocketChannel? _channel;
  final StreamController<dynamic> _streamController = StreamController.broadcast();
  bool _isConnected = false;

  void connect() {
    if (_isConnected) return;
    try {
      log("SocketService: Connecting to WebSocket at $_serverUrl...", name: 'SocketService');
      _channel = WebSocketChannel.connect(Uri.parse(_serverUrl));
      _isConnected = true;
      log("✅ SocketService: WebSocket connection established.", name: 'SocketService');

      _channel!.stream.listen(
            (data) => _streamController.add(json.decode(data)),
        onDone: () {
          log("SocketService: WebSocket connection closed.", name: 'SocketService');
          _isConnected = false;
        },
        onError: (error) {
          log("🔥 SocketService: WebSocket Error: $error", name: 'SocketService');
          _isConnected = false;
          _streamController.addError(error);
        },
      );
    } catch (e) {
      log('🔥 SocketService: Connection error during setup: $e', name: 'SocketService');
      _isConnected = false;
    }
  }

  void sendMessage(String message) {
    if (!_isConnected || _channel == null) {
      log("🔥 SocketService: Cannot send message. Not connected.", name: 'SocketService');
      return;
    }
    final data = {'message': message};
    _channel!.sink.add(json.encode(data));
  }

  Stream<dynamic> get stream => _streamController.stream;

  void dispose() {
    log("SocketService: Disposing...", name: 'SocketService');
    _channel?.sink.close();
    _streamController.close();
    _isConnected = false;
  }
}