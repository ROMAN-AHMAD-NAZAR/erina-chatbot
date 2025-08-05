import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home/home_screen.dart';
import '../services/chat_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

// Enhanced database configuration model with cloud support
class EnhancedDatabaseConfig {
  final String type;
  final String host;
  final int port;
  final String database;
  final String username;
  final String password;
  final bool useSSL;
  final String sslMode;
  final int timeoutSeconds;
  final String? cloudProvider;
  final String? connectionString;
  final int maxRetries;
  final int retryDelay;
  final String applicationName;
  final String charset;

  EnhancedDatabaseConfig({
    required this.type,
    required this.host,
    required this.port,
    required this.database,
    required this.username,
    required this.password,
    this.useSSL = false,
    this.sslMode = 'prefer',
    this.timeoutSeconds = 30,
    this.cloudProvider,
    this.connectionString,
    this.maxRetries = 3,
    this.retryDelay = 2,
    this.applicationName = 'AI_Database_Agent',
    this.charset = 'utf8mb4',
  });

  Map<String, dynamic> toMap() {
    return {
      'db_type': type.toLowerCase(),
      'host': host,
      'port': port,
      'dbname': database,
      'user': username,
      'password': password,
      'use_ssl': useSSL,
      'ssl_mode': sslMode,
      'timeout_seconds': timeoutSeconds,
      'cloud_provider': cloudProvider,
      'connection_string': connectionString,
      'max_retries': maxRetries,
      'retry_delay': retryDelay,
      'application_name': applicationName,
      'charset': charset,
    };
  }

  factory EnhancedDatabaseConfig.fromMap(Map<String, dynamic> map) {
    return EnhancedDatabaseConfig(
      type: map['type'] ?? 'PostgreSQL',
      host: map['host'] ?? '',
      port: map['port'] ?? 5432,
      database: map['database'] ?? '',
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      useSSL: map['useSSL'] ?? false,
      sslMode: map['sslMode'] ?? 'prefer',
      timeoutSeconds: map['timeoutSeconds'] ?? 30,
      cloudProvider: map['cloudProvider'],
      connectionString: map['connectionString'],
      maxRetries: map['maxRetries'] ?? 3,
      retryDelay: map['retryDelay'] ?? 2,
      applicationName: map['applicationName'] ?? 'AI_Database_Agent',
      charset: map['charset'] ?? 'utf8mb4',
    );
  }
}

class EnhancedDatabaseConnectPage extends StatefulWidget {
  const EnhancedDatabaseConnectPage({super.key});

  @override
  State<EnhancedDatabaseConnectPage> createState() => _EnhancedDatabaseConnectPageState();
}

class _EnhancedDatabaseConnectPageState extends State<EnhancedDatabaseConnectPage> {
  final _formKey = GlobalKey<FormState>();
  final ChatService _chatService = ChatService();

  // Controllers for text fields
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final hostController = TextEditingController();
  final portController = TextEditingController();
  final dbNameController = TextEditingController();
  final timeoutController = TextEditingController();
  final connectionStringController = TextEditingController();

  // State variables
  String selectedDbType = 'PostgreSQL';
  final dbTypes = ['PostgreSQL', 'MySQL', 'SQLite', 'MariaDB'];
  bool _isConnecting = false;
  bool _isTesting = false;
  bool _useSsl = false;
  String _sslMode = 'prefer';
  final sslModes = ['disable', 'allow', 'prefer', 'require', 'verify-ca', 'verify-full'];
  bool _canConnect = false;
  String _connectionStatus = '';
  bool _backendReachable = false;
  Map<String, dynamic>? _connectionInfo;
  String? _networkIP;
  String? _detectedCloudProvider;
  bool _useConnectionString = false;
  bool _showAdvancedOptions = false;

  // Cloud provider presets
  final Map<String, Map<String, dynamic>> cloudPresets = {
    'AWS RDS PostgreSQL': {
      'type': 'PostgreSQL',
      'port': 5432,
      'useSSL': true,
      'sslMode': 'require',
      'hostExample': 'mydb.123456789012.us-east-1.rds.amazonaws.com',
    },
    'AWS RDS MySQL': {
      'type': 'MySQL',
      'port': 3306,
      'useSSL': true,
      'hostExample': 'mydb.123456789012.us-east-1.rds.amazonaws.com',
    },
    'Google Cloud SQL': {
      'type': 'PostgreSQL',
      'port': 5432,
      'useSSL': true,
      'sslMode': 'require',
      'hostExample': '1.2.3.4',
    },
    'Azure Database': {
      'type': 'PostgreSQL',
      'port': 5432,
      'useSSL': true,
      'sslMode': 'require',
      'hostExample': 'myserver.postgres.database.azure.com',
    },
    'PlanetScale': {
      'type': 'MySQL',
      'port': 3306,
      'useSSL': true,
      'hostExample': 'aws.connect.psdb.cloud',
    },
    'Supabase': {
      'type': 'PostgreSQL',
      'port': 5432,
      'useSSL': true,
      'sslMode': 'require',
      'hostExample': 'db.your-project.supabase.co',
    },
    'Railway': {
      'type': 'PostgreSQL',
      'port': 5432,
      'useSSL': true,
      'hostExample': 'containers-us-west-1.railway.app',
    },
    'DigitalOcean': {
      'type': 'PostgreSQL',
      'port': 25060,
      'useSSL': true,
      'sslMode': 'require',
      'hostExample': 'db-postgresql-nyc1-12345-do-user-123456-0.b.db.ondigitalocean.com',
    },
  };

  @override
  void initState() {
    super.initState();
    _setDefaultValues();
    _loadSavedConfig();
    _checkBackendConnection();
    _getNetworkInfo();

    // Listen to all controllers to update UI state
    final controllers = [
      usernameController, passwordController, hostController,
      portController, dbNameController, timeoutController, connectionStringController
    ];

    for (final controller in controllers) {
      controller.addListener(_updateUiState);
    }

    hostController.addListener(_detectCloudProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    });
  }

  void _setDefaultValues() {
    hostController.text = '';
    portController.text = '';
    dbNameController.text = '';
    usernameController.text = '';
    passwordController.text = '';
    timeoutController.text = '30';
    connectionStringController.text = '';
  }

  void _detectCloudProvider() {
    final host = hostController.text.toLowerCase();
    String? provider;

    if (host.contains('.rds.amazonaws.com') || host.contains('.redshift.amazonaws.com')) {
      provider = 'AWS';
    } else if (host.contains('.cloudsql.') || host.contains('googleapis.com')) {
      provider = 'Google Cloud';
    } else if (host.contains('.database.windows.net') || host.contains('.database.azure.com')) {
      provider = 'Azure';
    } else if (host.contains('planetscale')) {
      provider = 'PlanetScale';
    } else if (host.contains('.digitalocean.com') || host.contains('.do.db')) {
      provider = 'DigitalOcean';
    } else if (host.contains('railway')) {
      provider = 'Railway';
    } else if (host.contains('supabase')) {
      provider = 'Supabase';
    } else if (host.contains('heroku')) {
      provider = 'Heroku';
    }

    if (provider != _detectedCloudProvider) {
      setState(() {
        _detectedCloudProvider = provider;
        // Auto-enable SSL for cloud providers
        if (provider != null && !_useSsl) {
          _useSsl = true;
          if (selectedDbType == 'PostgreSQL') {
            _sslMode = 'require';
          }
        }
      });
    }
  }

  Future<void> _getNetworkInfo() async {
    if (kIsWeb) return;

    try {
      final interfaces = await NetworkInterface.list();
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
            setState(() {
              _networkIP = addr.address;
            });
            break;
          }
        }
        if (_networkIP != null) break;
      }
    } catch (e) {
      print('Error getting network info: $e');
    }
  }

  Future<void> _loadSavedConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (prefs.containsKey('db_type')) {
        selectedDbType = prefs.getString('db_type') ?? 'PostgreSQL';
        hostController.text = prefs.getString('db_host') ?? '';
        portController.text = prefs.getInt('db_port')?.toString() ?? '';
        dbNameController.text = prefs.getString('db_name') ?? '';
        usernameController.text = prefs.getString('db_username') ?? '';
        passwordController.text = prefs.getString('db_password') ?? '';
        _useSsl = prefs.getBool('db_use_ssl') ?? false;
        _sslMode = prefs.getString('db_ssl_mode') ?? 'prefer';
        timeoutController.text = prefs.getInt('db_timeout')?.toString() ?? '30';
        connectionStringController.text = prefs.getString('db_connection_string') ?? '';
        _useConnectionString = prefs.getBool('db_use_connection_string') ?? false;

        setState(() {});
      } else {
        _setDefaultValues();
        setState(() {});
      }
    } catch (e) {
      print('Error loading saved config: $e');
      _setDefaultValues();
      setState(() {});
    }
  }

  @override
  void dispose() {
    final controllers = [
      usernameController, passwordController, hostController,
      portController, dbNameController, timeoutController, connectionStringController
    ];
    for (var controller in controllers) {
      controller.removeListener(_updateUiState);
      controller.dispose();
    }
    hostController.removeListener(_detectCloudProvider);
    super.dispose();
  }

  void _updateUiState() {
    final canConnect = _validateRequiredFields();
    if (canConnect != _canConnect) {
      setState(() {
        _canConnect = canConnect;
      });
    }
  }

  bool _validateRequiredFields() {
    if (_useConnectionString) {
      return connectionStringController.text.trim().isNotEmpty;
    }

    if (selectedDbType == 'SQLite') {
      return dbNameController.text.trim().isNotEmpty &&
          int.tryParse(timeoutController.text.trim()) != null;
    }

    return usernameController.text.trim().isNotEmpty &&
        passwordController.text.trim().isNotEmpty &&
        hostController.text.trim().isNotEmpty &&
        portController.text.trim().isNotEmpty &&
        dbNameController.text.trim().isNotEmpty &&
        int.tryParse(portController.text.trim()) != null &&
        int.tryParse(timeoutController.text.trim()) != null;
  }

  void _parseConnectionString(String connectionString) {
    try {
      final uri = Uri.parse(connectionString);

      if (uri.scheme.contains('postgresql') || uri.scheme.contains('postgres')) {
        selectedDbType = 'PostgreSQL';
      } else if (uri.scheme.contains('mysql')) {
        selectedDbType = 'MySQL';
      } else if (uri.scheme.contains('sqlite')) {
        selectedDbType = 'SQLite';
      }

      if (selectedDbType == 'SQLite') {
        hostController.text = '';
        portController.text = '';
        dbNameController.text = uri.path;
        usernameController.text = '';
        passwordController.text = '';
      } else {
        hostController.text = uri.host;
        portController.text = uri.port.toString();

        final pathSegments = uri.pathSegments;
        if (pathSegments.isNotEmpty) {
          dbNameController.text = pathSegments.first;
        }

        if (uri.userInfo.isNotEmpty) {
          final userInfo = uri.userInfo.split(':');
          if (userInfo.length >= 2) {
            usernameController.text = userInfo[0];
            passwordController.text = userInfo[1];
          }
        }

        // Parse SSL settings from query parameters
        final queryParams = uri.queryParameters;
        if (queryParams.containsKey('sslmode')) {
          _sslMode = queryParams['sslmode']!;
          _useSsl = _sslMode != 'disable';
        }
        if (queryParams.containsKey('ssl')) {
          _useSsl = queryParams['ssl']!.toLowerCase() == 'true';
        }
      }

      setState(() {});
    } catch (e) {
      print('Error parsing connection string: $e');
      _showSnackBar('Invalid connection string format', Colors.red);
    }
  }

  void _applyCloudPreset(String presetName) {
    final preset = cloudPresets[presetName];
    if (preset == null) return;

    setState(() {
      selectedDbType = preset['type'];
      portController.text = preset['port'].toString();
      _useSsl = preset['useSSL'] ?? false;
      _sslMode = preset['sslMode'] ?? 'prefer';

      // Show example host in hint, don't overwrite existing
      if (hostController.text.isEmpty) {
        // hostController.text = preset['hostExample'] ?? '';
      }
    });

    _showSnackBar('Applied $presetName preset configuration', Colors.green);
  }

  Future<void> _checkBackendConnection() async {
    try {
      setState(() {
        _backendReachable = false;
        _connectionStatus = 'Checking backend connection...';
      });

      final connectionInfo = await _chatService.getConnectionInfo();

      setState(() {
        _backendReachable = connectionInfo['isConnected'] ?? false;
        if (!_backendReachable) {
          _connectionStatus = connectionInfo['message'] ?? 'Unknown status';
        } else {
          _connectionStatus = 'Backend connected successfully';
        }
        _connectionInfo = connectionInfo;
      });

      if (_backendReachable) {
        print('✅ Backend is reachable');
      } else {
        print('❌ Backend is not reachable: ${connectionInfo['message']?.toString() ?? 'Unknown error'}');
      }
    } catch (e) {
      setState(() {
        _backendReachable = false;
        _connectionStatus = 'Error checking backend: $e';
      });
      print('Error checking backend connection: $e');
    }
  }

  Future<void> _testConnection() async {
    if (!_validateRequiredFields()) {
      _showSnackBar('Please fill in all required fields', Colors.red);
      return;
    }

    if (!_backendReachable) {
      _showSnackBar(
          "Backend server not reachable. Please ensure FastAPI is running.",
          Colors.red
      );
      return;
    }

    setState(() {
      _isTesting = true;
      _connectionStatus = '🔍 Testing database connection...';
    });

    try {
      final config = _buildDatabaseConfig();
      final result = await _testDatabaseConnectionDirect(config);

      setState(() {
        _isTesting = false;
        _connectionStatus = result['message'] ?? 'Unknown result';
      });

      _showSnackBar(
        result['success'] == true
            ? '✅ Database connection successful!'
            : (result['message'] ?? 'Connection failed'),
        result['success'] == true ? Colors.green : Colors.red,
      );

    } catch (e) {
      setState(() {
        _isTesting = false;
        _connectionStatus = 'Error testing connection: $e';
      });

      _showSnackBar('❌ Error testing connection: $e', Colors.red);
    }
  }

  Future<Map<String, dynamic>> _testDatabaseConnectionDirect(EnhancedDatabaseConfig config) async {
    try {
      await _chatService.getConnectionInfo();
      final baseUrl = _chatService.baseUrl;

      if (baseUrl == null) {
        return {
          'success': false,
          'message': 'Backend server not connected'
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/test-db-connection'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(config.toMap()),
      ).timeout(const Duration(seconds: 45)); // Longer timeout for cloud databases

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return {
          'success': responseData['success'] ?? false,
          'message': responseData['message'] ?? 'Database connection test completed'
        };
      } else {
        String errorMessage = 'Database connection failed';
        try {
          final errorData = jsonDecode(response.body);
          errorMessage = errorData['message'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Connection failed with status ${response.statusCode}';
        }
        return {
          'success': false,
          'message': errorMessage
        };
      }
    } catch (e) {
      String userFriendlyError;
      if (e is TimeoutException) {
        userFriendlyError = 'Database connection test timed out (this can happen with slow cloud databases)';
      } else if (e is SocketException) {
        userFriendlyError = 'Network connection failed';
      } else {
        userFriendlyError = 'Database connection test failed: ${e.toString()}';
      }

      return {
        'success': false,
        'message': userFriendlyError
      };
    }
  }

  EnhancedDatabaseConfig _buildDatabaseConfig() {
    final timeout = int.tryParse(timeoutController.text.trim()) ?? 30;
    final port = int.tryParse(portController.text.trim()) ?? (selectedDbType == 'PostgreSQL' ? 5432 : 3306);

    return EnhancedDatabaseConfig(
      type: selectedDbType,
      host: hostController.text.trim(),
      port: port,
      database: dbNameController.text.trim(),
      username: usernameController.text.trim(),
      password: passwordController.text.trim(),
      useSSL: _useSsl,
      sslMode: _sslMode,
      timeoutSeconds: timeout,
      cloudProvider: _detectedCloudProvider,
      connectionString: _useConnectionString ? connectionStringController.text.trim() : null,
    );
  }

  Future<void> _saveConfigToPrefs(EnhancedDatabaseConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('db_type', config.type);
    await prefs.setString('db_host', config.host);
    await prefs.setInt('db_port', config.port);
    await prefs.setString('db_name', config.database);
    await prefs.setString('db_username', config.username);
    await prefs.setString('db_password', config.password);
    await prefs.setBool('db_use_ssl', config.useSSL);
    await prefs.setString('db_ssl_mode', config.sslMode);
    await prefs.setInt('db_timeout', config.timeoutSeconds);
    await prefs.setString('db_connection_string', config.connectionString ?? '');
    await prefs.setBool('db_use_connection_string', _useConnectionString);
  }

  Future<void> _handleConnect() async {
    if (!_validateRequiredFields()) {
      _showSnackBar('Please fill in all required fields', Colors.red);
      return;
    }

    if (!_backendReachable) {
      _showSnackBar(
          "Backend server not reachable. Please ensure FastAPI is running.",
          Colors.red
      );
      return;
    }

    setState(() {
      _isConnecting = true;
      _connectionStatus = '🔐 Connecting to database...';
    });

    try {
      final config = _buildDatabaseConfig();
      final result = await _testDatabaseConnectionDirect(config);

      if (result['success'] == true) {
        await _saveConfigToPrefs(config);

        _showTopMiddleOverlay("✅ Connection Successful! Redirecting... 🎉", Colors.green);
        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          );
        }
      } else {
        _showSnackBar(result['message'] ?? 'Connection failed', Colors.red);
      }

      setState(() {
        _isConnecting = false;
        _connectionStatus = result['message'] ?? 'Unknown result';
      });

    } catch (e) {
      setState(() {
        _isConnecting = false;
        _connectionStatus = 'Error connecting: $e';
      });

      _showSnackBar('❌ Error connecting: $e', Colors.red);
    }
  }

  void _showSnackBar(String message, Color backgroundColor) {
    if (!mounted) return;

    // Show custom overlay in top middle for 0.5 seconds
    _showTopMiddleOverlay(message, backgroundColor);
  }

  void _showTopMiddleOverlay(String message, Color backgroundColor) {
    if (!mounted) return;

    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 20,
        left: 0,
        right: 0,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  backgroundColor == Colors.green ? Icons.check_circle : Icons.error,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(overlayEntry);

    // Remove overlay after 0.5 seconds
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        overlayEntry.remove();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enhanced Database Connection'),
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showConnectionInfoDialog(),
            tooltip: 'Connection Info',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Backend status indicator
              _buildBackendStatusCard(),

              // Cloud provider presets
              _buildCloudPresetsCard(),

              // Connection method selector
              _buildConnectionMethodCard(),

              // Connection string input (if enabled)
              if (_useConnectionString) ...[
                _buildConnectionStringCard(),
              ] else ...[
                // Manual configuration fields
                _buildManualConfigurationCard(),
              ],

              // Advanced options
              if (_showAdvancedOptions && !_useConnectionString) ...[
                _buildAdvancedOptionsCard(),
              ],

              // Connection status
              if (_connectionStatus.isNotEmpty) ...[
                _buildConnectionStatusCard(),
              ],

              const SizedBox(height: 24),
              // Action buttons
              _buildActionButtons(),

              // SQLite setup for testing
              _buildSQLiteSetupCard(),
              const SizedBox(height: 16),
              // Help and examples
              _buildHelpCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackendStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _backendReachable ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _backendReachable ? Colors.green : Colors.red,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _backendReachable ? Icons.check_circle : Icons.error,
                color: _backendReachable ? Colors.green : Colors.red,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _backendReachable
                      ? 'Backend Server Connected ✅'
                      : 'Backend Server Not Reachable ❌',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _backendReachable ? Colors.green.shade800 : Colors.red.shade800,
                  ),
                ),
              ),
              TextButton(
                onPressed: _checkBackendConnection,
                child: const Text('Retry'),
              ),
            ],
          ),
          if (!_backendReachable) ...[
            const SizedBox(height: 12),
            Text(
              'Make sure FastAPI server is running with:\nuvicorn main:app --host 0.0.0.0 --port 8000',
              style: TextStyle(
                fontSize: 13,
                color: Colors.red.shade700,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCloudPresetsCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        title: Row(
          children: [
            Icon(Icons.cloud, color: Colors.blue),
            const SizedBox(width: 8),
            const Text('Cloud Database Presets'),
          ],
        ),
        subtitle: Text('Quick setup for popular cloud providers'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: cloudPresets.length,
                  itemBuilder: (context, index) {
                    final presetName = cloudPresets.keys.elementAt(index);
                    final preset = cloudPresets[presetName]!;

                    return OutlinedButton(
                      onPressed: () => _applyCloudPreset(presetName),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            presetName,
                            style: const TextStyle(fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            '${preset['type']}:${preset['port']}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (_detectedCloudProvider != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.auto_fix_high, color: Colors.blue, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Detected: $_detectedCloudProvider',
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionMethodCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connection Method',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<bool>(
                    title: const Text('Manual Configuration'),
                    subtitle: const Text('Fill individual fields'),
                    value: false,
                    groupValue: _useConnectionString,
                    onChanged: (value) {
                      setState(() {
                        _useConnectionString = value!;
                      });
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                Expanded(
                  child: RadioListTile<bool>(
                    title: const Text('Connection String'),
                    subtitle: const Text('Single URL format'),
                    value: true,
                    groupValue: _useConnectionString,
                    onChanged: (value) {
                      setState(() {
                        _useConnectionString = value!;
                      });
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionStringCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Database Connection String',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: connectionStringController,
              decoration: InputDecoration(
                hintText: 'postgresql://user:password@host:port/database',
                border: OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(Icons.paste),
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data?.text != null) {
                      connectionStringController.text = data!.text!;
                      _parseConnectionString(data.text!);
                    }
                  },
                ),
              ),
              onChanged: (value) {
                if (value.isNotEmpty) {
                  _parseConnectionString(value);
                }
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Examples:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            _buildConnectionStringExample('PostgreSQL', 'postgresql://user:pass@host:5432/db'),
            _buildConnectionStringExample('MySQL', 'mysql://user:pass@host:3306/db'),
            _buildConnectionStringExample('SQLite', 'sqlite:///path/to/database.db'),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionStringExample(String title, String example) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$title:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                connectionStringController.text = example;
                _parseConnectionString(example);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  example,
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: Colors.blue.shade700,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.copy, size: 16),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: example));
              _showSnackBar('Copied to clipboard', Colors.green);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildManualConfigurationCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Database Configuration',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Database Type Selection
            _buildLabel('Database Type'),
            _buildDbTypeDropdown(),

            // Connection fields based on database type
            if (selectedDbType != 'SQLite') ...[
              _buildLabel('Host / Server Address'),
              TextFormField(
                controller: hostController,
                decoration: _buildInputDecoration(
                  hintText: _detectedCloudProvider != null
                      ? 'Enter your ${_detectedCloudProvider} database host'
                      : (!kIsWeb ? 'e.g., 192.168.1.100 (your computer\'s IP)' : 'e.g., localhost, 127.0.0.1'),
                  icon: Icons.dns_outlined,
                ),
              ),

              _buildLabel('Port'),
              TextFormField(
                controller: portController,
                keyboardType: TextInputType.number,
                decoration: _buildInputDecoration(
                  hintText: selectedDbType == 'PostgreSQL' ? '5432' : '3306',
                  icon: Icons.router_outlined,
                ),
              ),

              _buildLabel('Username'),
              TextFormField(
                controller: usernameController,
                decoration: _buildInputDecoration(
                  hintText: 'Database username',
                  icon: Icons.person_outline,
                ),
              ),

              _buildLabel('Password'),
              TextFormField(
                controller: passwordController,
                obscureText: true,
                decoration: _buildInputDecoration(
                  hintText: 'Database password',
                  icon: Icons.lock_outline,
                ),
              ),
            ],

            _buildLabel(selectedDbType == 'SQLite' ? 'Database File Path' : 'Database Name'),
            TextFormField(
              controller: dbNameController,
              decoration: _buildInputDecoration(
                hintText: selectedDbType == 'SQLite'
                    ? 'e.g., /path/to/database.db or :memory:'
                    : 'Database name',
                icon: Icons.storage_outlined,
              ),
            ),

            // SSL options for server databases
            if (selectedDbType != 'SQLite') ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Checkbox(
                    value: _useSsl,
                    onChanged: (value) => setState(() => _useSsl = value ?? false),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Use SSL/TLS Connection'),
                        if (_detectedCloudProvider != null)
                          Text(
                            'Recommended for ${_detectedCloudProvider}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              if (_useSsl && selectedDbType == 'PostgreSQL') ...[
                const SizedBox(height: 8),
                _buildLabel('SSL Mode'),
                DropdownButtonFormField<String>(
                  value: _sslMode,
                  decoration: _buildInputDecoration(icon: Icons.security),
                  items: sslModes.map((mode) => DropdownMenuItem(
                    value: mode,
                    child: Text(mode),
                  )).toList(),
                  onChanged: (value) => setState(() => _sslMode = value!),
                ),
              ],
            ],

            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => setState(() => _showAdvancedOptions = !_showAdvancedOptions),
              icon: Icon(_showAdvancedOptions ? Icons.expand_less : Icons.expand_more),
              label: Text('Advanced Options'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedOptionsCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Advanced Options',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            _buildLabel('Connection Timeout (seconds)'),
            TextFormField(
              controller: timeoutController,
              keyboardType: TextInputType.number,
              decoration: _buildInputDecoration(
                hintText: '30 (recommended for cloud databases: 45-60)',
                icon: Icons.timer_outlined,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _connectionStatus.contains('success') || _connectionStatus.contains('successful')
            ? Colors.green.shade50
            : _connectionStatus.contains('Testing') || _connectionStatus.contains('🔍')
            ? Colors.blue.shade50
            : Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _connectionStatus.contains('success') || _connectionStatus.contains('successful')
              ? Colors.green
              : _connectionStatus.contains('Testing') || _connectionStatus.contains('🔍')
              ? Colors.blue
              : Colors.red,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _connectionStatus.contains('success') || _connectionStatus.contains('successful')
                ? Icons.check_circle
                : _connectionStatus.contains('Testing') || _connectionStatus.contains('🔍')
                ? Icons.hourglass_empty
                : Icons.error,
            color: _connectionStatus.contains('success') || _connectionStatus.contains('successful')
                ? Colors.green
                : _connectionStatus.contains('Testing') || _connectionStatus.contains('🔍')
                ? Colors.blue
                : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _connectionStatus,
              style: TextStyle(
                fontSize: 14,
                color: _connectionStatus.contains('success') || _connectionStatus.contains('successful')
                    ? Colors.green.shade800
                    : _connectionStatus.contains('Testing') || _connectionStatus.contains('🔍')
                    ? Colors.blue.shade800
                    : Colors.red.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: (_isTesting || _isConnecting || !_backendReachable || !_canConnect) ? null : _testConnection,
            icon: _isTesting
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.wifi_protected_setup),
            label: Text(_isTesting ? 'Testing Connection...' : 'Test Connection'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: Theme.of(context).primaryColor),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: (_isConnecting || _isTesting || !_canConnect || !_backendReachable) ? null : _handleConnect,
            icon: _isConnecting
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.link, color: Colors.white),
            label: Text(
              _isConnecting ? 'Connecting...' : 'Connect to Database',
              style: const TextStyle(fontSize: 16, color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF38A169),
              disabledBackgroundColor: Colors.grey.shade400,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSQLiteSetupCard() {
    return Card(
      child: ExpansionTile(
        title: Row(
          children: [
            Icon(Icons.storage, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('Quick SQLite Setup'),
          ],
        ),
        subtitle: const Text('Set up a local SQLite database for testing'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Having trouble with cloud databases?',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Set up a local SQLite database for immediate testing of the chatbot\'s database query functionality.',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _createSampleSQLiteDatabase,
                  icon: const Icon(Icons.storage),
                  label: const Text('Setup SQLite Database'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpCard() {
    return Card(
      child: ExpansionTile(
        title: Row(
          children: [
            Icon(Icons.help_outline, color: Colors.blue),
            const SizedBox(width: 8),
            const Text('Connection Help & Examples'),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Local Database Examples:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildHelpExample('Local PostgreSQL', 'Host: localhost, Port: 5432'),
                _buildHelpExample('Local MySQL', 'Host: localhost, Port: 3306'),
                _buildHelpExample('SQLite File', 'Path: /path/to/database.db'),
                _buildHelpExample('SQLite Memory', 'Path: :memory:'),

                const SizedBox(height: 16),
                Text(
                  'Remote/Cloud Database Tips:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  '• Enable SSL for cloud databases (AWS RDS, Google Cloud SQL, etc.)\n'
                      '• Use longer timeouts (45-60 seconds) for cloud connections\n'
                      '• Ensure your IP is whitelisted in cloud provider firewall\n'
                      '• For mobile testing, use your computer\'s local IP (e.g., 192.168.1.100)\n'
                      '• Check that database server is running and accessible',
                  style: TextStyle(fontSize: 13),
                ),

                if (!kIsWeb) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Mobile Development:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Start FastAPI with: uvicorn main:app --host 0.0.0.0 --port 8000\n'
                        '• Use your computer\'s IP address instead of localhost\n'
                        '• Ensure both devices are on the same WiFi network',
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpExample(String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(Icons.circle, size: 6, color: Colors.grey),
          const SizedBox(width: 8),
          SizedBox(
            width: 120,
            child: Text(
              '$title:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              description,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
        ],
      ),
    );
  }

  void _showConnectionInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connection Information'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInfoRow('Platform', _connectionInfo?['platform'] ?? 'Unknown'),
              _buildInfoRow('Backend URL', _connectionInfo?['baseUrl'] ?? 'Not configured'),
              _buildInfoRow('WebSocket URL', _connectionInfo?['wsUrl'] ?? 'Not configured'),
              if (!kIsWeb) ...[
                if (_networkIP != null) _buildInfoRow('Device IP', _networkIP!),
              ],
              _buildInfoRow('Backend Status', _backendReachable ? 'Connected' : 'Disconnected'),
              _buildInfoRow('Form Validation', _canConnect ? 'Valid' : 'Invalid'),
              _buildInfoRow('Database Type', selectedDbType),
              if (_detectedCloudProvider != null)
                _buildInfoRow('Detected Provider', _detectedCloudProvider!),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDbTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: selectedDbType,
      decoration: _buildInputDecoration(icon: Icons.storage),
      items: dbTypes.map((type) => DropdownMenuItem(
        value: type,
        child: Row(
          children: [
            Icon(
              type == 'PostgreSQL'
                  ? Icons.storage
                  : type == 'MySQL' || type == 'MariaDB'
                  ? Icons.dataset
                  : Icons.folder,
              size: 18,
              color: Colors.grey.shade600,
            ),
            const SizedBox(width: 8),
            Text(type),
          ],
        ),
      )).toList(),
      onChanged: (value) {
        setState(() {
          selectedDbType = value!;
          // Suggest default port based on database type
          if (value == 'PostgreSQL') {
            if (portController.text.isEmpty || portController.text == '3306') {
              portController.text = '5432';
            }
          } else if (value == 'MySQL' || value == 'MariaDB') {
            if (portController.text.isEmpty || portController.text == '5432') {
              portController.text = '3306';
            }
          } else if (value == 'SQLite') {
            portController.text = '';
            hostController.text = '';
          }
        });
      },
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0, top: 16.0),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    String? hintText,
    IconData? icon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: icon != null
          ? Icon(icon, color: const Color(0xFF48BB78))
          : null,
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: Color(0xFF48BB78), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: Colors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  // Add DNS resolution test
  Future<bool> _testDNSResolution(String hostname) async {
    try {
      final result = await InternetAddress.lookup(hostname);
      return result.isNotEmpty;
    } catch (e) {
      print('DNS resolution failed for $hostname: $e');
      return false;
    }
  }

  // Enhanced connection test with DNS check
  Future<Map<String, dynamic>> _testConnectionWithDNS() async {
    final hostname = hostController.text.trim();
    
    // First test DNS resolution
    final dnsResolved = await _testDNSResolution(hostname);
    if (!dnsResolved) {
      return {
        'success': false,
        'message': 'DNS resolution failed',
        'details': 'Cannot resolve hostname: $hostname',
        'suggestions': [
          'Check your internet connection',
          'Try using a different DNS server (8.8.8.8 or 1.1.1.1)',
          'Verify the hostname is correct',
          'Contact your database provider for the correct hostname'
        ]
      };
    }

    // Then test database connection
    final config = _buildDatabaseConfig();
    return await _testDatabaseConnectionDirect(config);
  }

  // Create sample SQLite database for testing
  Future<void> _createSampleSQLiteDatabase() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Set SQLite configuration
      await prefs.setString('db_type', 'sqlite');
      await prefs.setString('db_name', 'sample_database.db');
      await prefs.setString('db_host', '');
      await prefs.setInt('db_port', 0);
      await prefs.setString('db_username', '');
      await prefs.setString('db_password', '');
      await prefs.setBool('db_use_ssl', false);
      await prefs.setInt('db_timeout', 30);

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ Sample SQLite database configured for testing'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('Error creating sample SQLite database: $e');
    }
  }
}