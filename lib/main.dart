// /lib/main.dart

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:untitled/screens/splash_screen.dart';
import 'package:untitled/services/backend_launcher.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Start the backend server automatically
  await _initializeBackend();

  runApp(const MyApp());
}

Future<void> _initializeBackend() async {
  try {
    print('🚀 Initializing backend server...');
    print('📱 Platform: ${defaultTargetPlatform}');
    print('🌐 Is Web: $kIsWeb');
    
    // Start backend and wait for it to actually start
    final success = await BackendLauncher.startBackend();
    
    if (success) {
      if (kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
        print('✅ Embedded Dart backend started successfully!');
        print('🌐 Backend is running inside the app');
        print('🔗 Backend URL: http://localhost:8000');
      } else {
        print('✅ Python backend started successfully!');
        print('💻 Backend is running as a separate process');
        print('🔗 Backend URL: http://localhost:8000');
      }
      
      // Test the backend connection
      print('🔍 Testing backend connection...');
      try {
        String testUrl;
        if (kIsWeb) {
          testUrl = 'http://localhost:8000/health';
        } else if (defaultTargetPlatform == TargetPlatform.android) {
          testUrl = 'http://10.0.2.2:8000/health'; // Android emulator
        } else {
          testUrl = 'http://localhost:8000/health';
        }
        
        final response = await http.get(Uri.parse(testUrl));
        if (response.statusCode == 200) {
          print('✅ Backend health check passed!');
        } else {
          print('⚠️ Backend health check failed: ${response.statusCode}');
        }
      } catch (e) {
        print('❌ Backend health check failed: $e');
      }
    } else {
      print('❌ Failed to start backend server');
      print('📋 Please check the logs above for more details');
    }
  } catch (e) {
    print('❌ Error initializing backend: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // --- THIS IS THE LINE THAT REMOVES THE BANNER ---
      debugShowCheckedModeBanner: false,

      title: 'Erina',
      theme: ThemeData(
        primarySwatch: Colors.green,
        // Set the app's primary color to green for consistency
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const SplashScreen(),
    );
  }
}