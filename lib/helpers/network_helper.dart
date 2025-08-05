// File: lib/helpers/network_helper.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class NetworkHelper {
  static NetworkHelper? _instance;
  static NetworkHelper get instance => _instance ??= NetworkHelper._();
  NetworkHelper._();

  // Common ports and IPs to try for development
  static const List<String> commonDevPorts = ['8000', '8080', '3000', '5000'];
  static const List<String> commonDevIPs = [
    '10.0.2.2',      // Android emulator
    '127.0.0.1',     // iOS simulator / localhost
    '192.168.1.',    // Common home network range
    '192.168.0.',    // Common home network range
    '10.0.0.',       // Common office network range
  ];

  // Get device's local IP address
  Future<String?> getDeviceIP() async {
    if (kIsWeb) return null;

    try {
      final interfaces = await NetworkInterface.list();
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 &&
              !addr.isLoopback &&
              !addr.address.startsWith('169.254')) { // Skip link-local addresses
            return addr.address;
          }
        }
      }
    } catch (e) {
      print('Error getting device IP: $e');
    }
    return null;
  }

  // Auto-discover backend server on local network
  Future<List<String>> discoverBackendServers({
    int timeoutSeconds = 2,
    List<String> customIPs = const [],
  }) async {
    if (kIsWeb) {
      return ['http://localhost:8000']; // Web only supports localhost
    }

    final List<String> workingUrls = [];
    final List<String> candidateIPs = [...customIPs];

    // Add common development IPs
    final deviceIP = await getDeviceIP();
    if (deviceIP != null) {
      final subnet = deviceIP.substring(0, deviceIP.lastIndexOf('.') + 1);
      candidateIPs.addAll([
        '${subnet}1',   // Common router IP
        '${subnet}100', // Common computer IP
        '${subnet}101', // Common computer IP
        '${subnet}102', // Common computer IP
      ]);
    }

    // Add standard development IPs
    candidateIPs.addAll([
      '10.0.2.2',     // Android emulator host
      '127.0.0.1',    // Localhost
      '192.168.1.1',  // Common router
      '192.168.1.100',
      '192.168.1.101',
      '192.168.0.1',  // Common router
      '192.168.0.100',
      '192.168.0.101',
    ]);

    // Test each IP with common ports
    final futures = <Future<void>>[];

    for (String ip in candidateIPs.toSet()) { // Remove duplicates
      for (String port in commonDevPorts) {
        futures.add(_testBackendUrl('http://$ip:$port', timeoutSeconds).then((isWorking) {
          if (isWorking) {
            workingUrls.add('http://$ip:$port');
          }
        }));
      }
    }

    // Wait for all tests to complete
    await Future.wait(futures);

    return workingUrls;
  }

  // Test if a specific backend URL is reachable
  Future<bool> _testBackendUrl(String url, int timeoutSeconds) async {
    try {
      final response = await http.get(
        Uri.parse('$url/'),
        headers: {'Accept': 'application/json'},
      ).timeout(Duration(seconds: timeoutSeconds));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Get network diagnostics information
  Future<Map<String, dynamic>> getNetworkDiagnostics() async {
    final diagnostics = <String, dynamic>{
      'platform': kIsWeb ? 'web' : 'mobile',
      'deviceIP': null,
      'networkInterfaces': <String>[],
      'reachableBackends': <String>[],
    };

    if (!kIsWeb) {
      try {
        // Get device IP
        diagnostics['deviceIP'] = await getDeviceIP();

        // Get all network interfaces
        final interfaces = await NetworkInterface.list();
        final interfaceInfo = <String>[];

        for (var interface in interfaces) {
          for (var addr in interface.addresses) {
            if (addr.type == InternetAddressType.IPv4) {
              interfaceInfo.add('${interface.name}: ${addr.address}');
            }
          }
        }
        diagnostics['networkInterfaces'] = interfaceInfo;

        // Find reachable backends
        diagnostics['reachableBackends'] = await discoverBackendServers(timeoutSeconds: 3);

      } catch (e) {
        diagnostics['error'] = e.toString();
      }
    }

    return diagnostics;
  }

  // Generate setup instructions based on current network
  Future<String> generateSetupInstructions() async {
    if (kIsWeb) {
      return '''
Web Platform Setup:
1. Make sure FastAPI is running locally:
   uvicorn main:app --host localhost --port 8000

2. Your backend should be accessible at:
   http://localhost:8000
''';
    }

    final deviceIP = await getDeviceIP();
    final reachableBackends = await discoverBackendServers();

    String instructions = '''
Mobile Platform Setup:

1. Start your FastAPI server with external access:
   uvicorn main:app --host 0.0.0.0 --port 8000

2. Network Information:
   • Your mobile device IP: ${deviceIP ?? 'Unable to detect'}
''';

    if (reachableBackends.isNotEmpty) {
      instructions += '''
   • Found working backend servers:
${reachableBackends.map((url) => '     - $url').join('\n')}

3. Use one of the working backend URLs above in your app.
''';
    } else {
      instructions += '''
   • No backend servers found on your network

3. Troubleshooting:
   • Ensure both devices are on the same WiFi network
   • Check if your computer's firewall is blocking port 8000
   • Try manually entering your computer's IP address
   • Make sure FastAPI is started with --host 0.0.0.0
''';
    }

    return instructions;
  }

  // Get suggested backend URLs for current network
  Future<List<String>> getSuggestedBackendUrls() async {
    if (kIsWeb) {
      return ['http://localhost:8000'];
    }

    final reachableBackends = await discoverBackendServers();
    if (reachableBackends.isNotEmpty) {
      return reachableBackends;
    }

    // If no backends found, suggest based on device IP
    final deviceIP = await getDeviceIP();
    if (deviceIP != null) {
      final subnet = deviceIP.substring(0, deviceIP.lastIndexOf('.') + 1);
      return [
        'http://${subnet}1:8000',   // Router
        'http://${subnet}100:8000', // Common computer IP
        'http://${subnet}101:8000', // Common computer IP
      ];
    }

    // Fallback suggestions
    return [
      'http://10.0.2.2:8000',     // Android emulator
      'http://192.168.1.100:8000', // Common home network
      'http://192.168.0.100:8000', // Common home network
    ];
  }
}