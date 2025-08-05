// lib/services/backend_launcher.dart

import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:path/path.dart' as path;
import 'package:flutter/foundation.dart';
import 'package:untitled/services/dart_backend_service.dart';
import 'package:http/http.dart' as http;

class BackendLauncher {
  static Process? _backendProcess;
  static bool _isBackendRunning = false;
  static final StreamController<String> _logController = StreamController<String>.broadcast();
  static Stream<String> get logs => _logController.stream;
  static final Completer<bool> _startupCompleter = Completer<bool>();
  
  // Dart backend service for mobile/web
  static final DartBackendService _dartBackend = DartBackendService();

  static Future<bool> startBackend() async {
    // Use Dart backend for mobile and web
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      _logController.add('Using embedded Dart backend for ${kIsWeb ? 'web' : 'mobile'} platform');
      return await _startDartBackend();
    }

    // Use Python backend for desktop
    _logController.add('Using Python backend for desktop platform');
    return await _startPythonBackend();
  }

  // Start Dart backend (for mobile/web)
  static Future<bool> _startDartBackend() async {
    try {
      _logController.add('🚀 Starting Dart backend for ${kIsWeb ? 'web' : 'mobile'} platform...');
      
      final success = await _dartBackend.startBackend();
      
      if (success) {
        _isBackendRunning = true;
        _logController.add('✅ Dart backend started successfully!');
        _logController.add('🌐 Backend available at: http://localhost:8000');
        
        // Test the backend connection
        await _testBackendConnection();
      } else {
        _logController.add('❌ Failed to start Dart backend');
        _logController.add('💡 This might be due to port 8000 being in use');
        _logController.add('💡 Try refreshing the page or restarting the app');
      }
      return success;
    } catch (e) {
      _logController.add('❌ Error starting Dart backend: $e');
      return false;
    }
  }

  // Test backend connection
  static Future<void> _testBackendConnection() async {
    try {
      _logController.add('🔍 Testing backend connection...');
      
      // Use the correct URL based on platform
      String testUrl;
      if (kIsWeb) {
        testUrl = 'http://localhost:8000/health';
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        testUrl = 'http://10.0.2.2:8000/health'; // Android emulator
      } else {
        testUrl = 'http://localhost:8000/health';
      }
      
      final response = await http.get(
        Uri.parse(testUrl),
      ).timeout(const Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        _logController.add('✅ Backend connection test successful!');
      } else {
        _logController.add('⚠️ Backend connection test failed: ${response.statusCode}');
      }
    } catch (e) {
      _logController.add('❌ Backend connection test failed: $e');
    }
  }

  // Start Python backend (for desktop)
  static Future<bool> _startPythonBackend() async {
    if (_isBackendRunning) {
      _logController.add('Backend is already running');
      return true;
    }

    try {
      _logController.add('Starting Python backend server...');
      
      // Get the backend directory path
      final backendDir = path.join(Directory.current.path, 'backend_agent');
      final backendDirExists = await Directory(backendDir).exists();
      
      if (!backendDirExists) {
        _logController.add('Error: Backend directory not found at $backendDir');
        return false;
      }

      _logController.add('Backend directory found at: $backendDir');

      // Check if Python is available (try both 'python' and 'py')
      ProcessResult? pythonResult;
      String pythonCommand = 'python';
      
      try {
        pythonResult = await Process.run('python', ['--version']);
      } catch (e) {
        try {
          pythonResult = await Process.run('py', ['--version']);
          pythonCommand = 'py';
        } catch (e) {
          _logController.add('Error: Python is not installed or not in PATH');
          return false;
        }
      }
      
      if (pythonResult!.exitCode != 0) {
        _logController.add('Error: Python is not installed or not in PATH');
        _logController.add('Python check result: ${pythonResult.stderr}');
        return false;
      }

      _logController.add('Python found: ${pythonResult.stdout}');
      _logController.add('Using Python command: $pythonCommand');

      // Check if requirements are installed
      final requirementsFile = path.join(backendDir, 'requirements.txt');
      final requirementsExist = await File(requirementsFile).exists();
      
      if (requirementsExist) {
        _logController.add('Installing Python dependencies...');
        final installResult = await Process.run(
          pythonCommand, 
          ['-m', 'pip', 'install', '-r', requirementsFile],
          workingDirectory: backendDir,
        );
        
        if (installResult.exitCode != 0) {
          _logController.add('Warning: Failed to install dependencies: ${installResult.stderr}');
        } else {
          _logController.add('Dependencies installed successfully');
        }
      } else {
        _logController.add('Warning: requirements.txt not found, skipping dependency installation');
      }

      // Start the backend server
      _logController.add('Launching Python backend server...');
      
      _backendProcess = await Process.start(
        pythonCommand,
        ['main.py'],
        workingDirectory: backendDir,
        environment: {
          'PYTHONPATH': backendDir,
          'PYTHONUNBUFFERED': '1',
        },
      );

      // Listen to backend output
      _backendProcess!.stdout.transform(const Utf8Decoder()).listen((data) {
        _logController.add('Backend: $data');
        if (data.contains('Uvicorn running on') || data.contains('Application startup complete')) {
          _isBackendRunning = true;
          _logController.add('✅ Python backend server started successfully!');
          if (!_startupCompleter.isCompleted) {
            _startupCompleter.complete(true);
          }
        }
      });

      _backendProcess!.stderr.transform(const Utf8Decoder()).listen((data) {
        _logController.add('Backend Error: $data');
        if (data.contains('Error') || data.contains('Exception')) {
          if (!_startupCompleter.isCompleted) {
            _startupCompleter.complete(false);
          }
        }
      });

      // Handle process exit
      _backendProcess!.exitCode.then((exitCode) {
        _isBackendRunning = false;
        _logController.add('Backend process exited with code: $exitCode');
        if (!_startupCompleter.isCompleted) {
          _startupCompleter.complete(false);
        }
      });

      // Wait for backend to start (with timeout)
      try {
        final result = await _startupCompleter.future.timeout(
          const Duration(seconds: 30),
          onTimeout: () {
            _logController.add('Backend startup timed out after 30 seconds');
            return false;
          },
        );
        return result;
      } catch (e) {
        _logController.add('Error waiting for backend startup: $e');
        return false;
      }

    } catch (e) {
      _logController.add('Error starting backend: $e');
      return false;
    }
  }

  static Future<void> stopBackend() async {
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      await _dartBackend.stopBackend();
      _isBackendRunning = false;
    } else {
      if (_backendProcess != null) {
        _logController.add('Stopping Python backend server...');
        _backendProcess!.kill();
        _backendProcess = null;
        _isBackendRunning = false;
        _logController.add('Python backend server stopped');
      }
    }
  }

  static bool get isRunning => _isBackendRunning;

  static void dispose() {
    stopBackend();
    _logController.close();
    _dartBackend.dispose();
  }
} 