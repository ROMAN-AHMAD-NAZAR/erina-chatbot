// File: lib/helpers/database_helper.dart

import 'package:postgres/postgres.dart' as pg;
// Note: mysql1 package is commented out - uncomment when available
// import 'package:mysql1/mysql1.dart' as mysql;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class DatabaseHelper {
  static DatabaseHelper? _instance;
  static DatabaseHelper get instance => _instance ??= DatabaseHelper._();
  DatabaseHelper._();

  pg.PostgreSQLConnection? _pgConnection;
  // mysql.MySqlConnection? _mysqlConnection; // Uncomment when mysql1 is available

  String? _currentDbType;
  bool _isConnected = false;

  bool get isConnected => _isConnected;
  String? get currentDbType => _currentDbType;

  // Initialize connection from saved preferences
  Future<bool> initializeFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final dbType = prefs.getString('db_type');
      final host = prefs.getString('db_host');
      final port = prefs.getInt('db_port');
      final database = prefs.getString('db_name');
      final username = prefs.getString('db_username');
      final password = prefs.getString('db_password');
      final useSSL = prefs.getBool('db_use_ssl') ?? false;
      final timeout = prefs.getInt('db_timeout') ?? 30;

      if (dbType == null || host == null || port == null ||
          database == null || username == null || password == null) {
        return false;
      }

      final config = DatabaseConfig(
        type: dbType,
        host: host,
        port: port,
        database: database,
        username: username,
        password: password,
        useSSL: useSSL,
        timeoutSeconds: timeout,
      );

      return await connect(config);
    } catch (e) {
      print('Error initializing database from preferences: $e');
      return false;
    }
  }

  // Connect to database
  Future<bool> connect(DatabaseConfig config) async {
    try {
      await disconnect(); // Close any existing connection

      // For web environment, we simulate the connection
      if (kIsWeb) {
        _currentDbType = config.type;
        _isConnected = true;
        return true;
      }

      if (config.type == 'PostgreSQL') {
        return await _connectPostgreSQL(config);
      } else if (config.type == 'MySQL') {
        return await _connectMySQL(config);
      }

      return false;
    } catch (e) {
      print('Database connection error: $e');
      return false;
    }
  }

  Future<bool> _connectPostgreSQL(DatabaseConfig config) async {
    try {
      _pgConnection = pg.PostgreSQLConnection(
        config.host,
        config.port,
        config.database,
        username: config.username,
        password: config.password,
        timeoutInSeconds: config.timeoutSeconds,
        useSSL: config.useSSL,
      );

      await _pgConnection!.open();
      _currentDbType = 'PostgreSQL';
      _isConnected = true;
      return true;
    } catch (e) {
      _pgConnection = null;
      _isConnected = false;
      rethrow;
    }
  }

  Future<bool> _connectMySQL(DatabaseConfig config) async {
    try {
      // Return false when mysql1 package is not available
      throw Exception('MySQL support requires mysql1 package to be added to pubspec.yaml.\n\nTo enable MySQL support:\n1. Add "mysql1: ^0.20.0" to pubspec.yaml\n2. Run "flutter pub get"\n3. Uncomment MySQL import and code in this file');

      /* Uncomment when mysql1 is available:
      final settings = mysql.ConnectionSettings(
        host: config.host,
        port: config.port,
        user: config.username,
        password: config.password,
        db: config.database,
        useSSL: config.useSSL,
        timeout: Duration(seconds: config.timeoutSeconds),
      );

      _mysqlConnection = await mysql.MySqlConnection.connect(settings);
      _currentDbType = 'MySQL';
      _isConnected = true;
      return true;
      */
    } catch (e) {
      // _mysqlConnection = null;
      _isConnected = false;
      rethrow;
    }
  }

  // Disconnect from database
  Future<void> disconnect() async {
    try {
      if (_pgConnection != null) {
        await _pgConnection!.close();
        _pgConnection = null;
      }

      /* Uncomment when mysql1 is available:
      if (_mysqlConnection != null) {
        await _mysqlConnection!.close();
        _mysqlConnection = null;
      }
      */

      _isConnected = false;
      _currentDbType = null;
    } catch (e) {
      print('Error disconnecting from database: $e');
    }
  }

  // Execute query
  Future<List<List<dynamic>>> query(String sql, [Map<String, dynamic>? substitutionValues]) async {
    if (!_isConnected) {
      throw Exception('Database not connected');
    }

    // For web environment, return empty results or mock data
    if (kIsWeb) {
      // You can add mock data here for testing purposes
      return [];
    }

    try {
      if (_currentDbType == 'PostgreSQL' && _pgConnection != null) {
        final results = await _pgConnection!.query(sql, substitutionValues: substitutionValues);
        return results.map((row) => row.toList()).toList();
      }

      /* Uncomment when mysql1 is available:
      else if (_currentDbType == 'MySQL' && _mysqlConnection != null) {
        final results = await _mysqlConnection!.query(sql, substitutionValues?.values.toList());
        return results.map((row) => row.toList()).toList();
      }
      */

      throw Exception('No active database connection');
    } catch (e) {
      print('Query execution error: $e');
      rethrow;
    }
  }

  // Execute update/insert/delete queries
  Future<int> execute(String sql, [Map<String, dynamic>? substitutionValues]) async {
    if (!_isConnected) {
      throw Exception('Database not connected');
    }

    // For web environment, return mock result
    if (kIsWeb) {
      return 0;
    }

    try {
      if (_currentDbType == 'PostgreSQL' && _pgConnection != null) {
        final result = await _pgConnection!.execute(sql, substitutionValues: substitutionValues);
        return result;
      }

      /* Uncomment when mysql1 is available:
      else if (_currentDbType == 'MySQL' && _mysqlConnection != null) {
        final results = await _mysqlConnection!.query(sql, substitutionValues?.values.toList());
        return results.affectedRows ?? 0;
      }
      */

      throw Exception('No active database connection');
    } catch (e) {
      print('Execute error: $e');
      rethrow;
    }
  }

  // Test connection without saving
  Future<ConnectionResult> testConnection(DatabaseConfig config) async {
    // Handle web environment separately
    if (kIsWeb) {
      return _simulateWebConnection(config);
    }

    if (config.type == 'PostgreSQL') {
      return await _testPostgreSQLConnection(config);
    } else if (config.type == 'MySQL') {
      return await _testMySQLConnection(config);
    }

    return ConnectionResult(
      success: false,
      message: 'Unsupported database type: ${config.type}',
    );
  }

  // Simulate connection for web environment
  Future<ConnectionResult> _simulateWebConnection(DatabaseConfig config) async {
    // Add a delay to simulate connection testing
    await Future.delayed(const Duration(seconds: 2));

    // Basic validation checks
    if (config.host.isEmpty || config.username.isEmpty || config.password.isEmpty || config.database.isEmpty) {
      return ConnectionResult(
        success: false,
        message: 'Missing required connection parameters',
      );
    }

    // For demonstration purposes, we'll accept the connection as successful
    return ConnectionResult(
      success: true,
      message: 'Connection simulation successful!\n\nNote: In web environment, actual database connections require a backend service.\nThis is a simulated connection for demonstration purposes.',
    );
  }

  Future<ConnectionResult> _testPostgreSQLConnection(DatabaseConfig config) async {
    pg.PostgreSQLConnection? testConnection;
    try {
      testConnection = pg.PostgreSQLConnection(
        config.host,
        config.port,
        config.database,
        username: config.username,
        password: config.password,
        timeoutInSeconds: config.timeoutSeconds,
        useSSL: config.useSSL,
      );

      await testConnection.open().timeout(
        Duration(seconds: config.timeoutSeconds),
        onTimeout: () => throw TimeoutException('Connection timeout'),
      );

      final result = await testConnection.query('SELECT version()');
      final version = result.isNotEmpty ? result.first[0].toString() : 'Unknown';

      return ConnectionResult(
        success: true,
        message: 'Connected successfully to PostgreSQL\nVersion: $version',
      );
    } on TimeoutException catch (e) {
      return ConnectionResult(
        success: false,
        message: 'Connection timeout: ${e.message}',
        errorCode: 'TIMEOUT',
      );
    } on SocketException catch (e) {
      return ConnectionResult(
        success: false,
        message: 'Network error: Unable to reach ${config.host}:${config.port}',
        errorCode: 'NETWORK_ERROR',
      );
    } catch (e) {
      String errorMessage = 'Connection failed: ';
      if (e.toString().contains('authentication')) {
        errorMessage = 'Authentication failed: Invalid username or password';
      } else if (e.toString().contains('database') && e.toString().contains('does not exist')) {
        errorMessage = 'Database "${config.database}" does not exist';
      } else if (e.toString().contains('connection refused')) {
        errorMessage = 'Connection refused: Server may be down or port blocked';
      } else {
        errorMessage += e.toString();
      }

      return ConnectionResult(
        success: false,
        message: errorMessage,
      );
    } finally {
      try {
        await testConnection?.close();
      } catch (e) {
        print('Error closing test connection: $e');
      }
    }
  }

  Future<ConnectionResult> _testMySQLConnection(DatabaseConfig config) async {
    try {
      // Return clear message when mysql1 package is not available
      return ConnectionResult(
        success: false,
        message: 'MySQL support requires mysql1 package to be added to pubspec.yaml.\n\nTo enable MySQL support:\n1. Add "mysql1: ^0.20.0" to pubspec.yaml\n2. Run "flutter pub get"\n3. Uncomment MySQL import and code',
        errorCode: 'PACKAGE_NOT_AVAILABLE',
      );

      /* Uncomment when mysql1 is available:
      final settings = mysql.ConnectionSettings(
        host: config.host,
        port: config.port,
        user: config.username,
        password: config.password,
        db: config.database,
        useSSL: config.useSSL,
        timeout: Duration(seconds: config.timeoutSeconds),
      );

      final connection = await mysql.MySqlConnection.connect(settings).timeout(
        Duration(seconds: config.timeoutSeconds),
      );

      final result = await connection.query('SELECT VERSION()');
      final version = result.isNotEmpty ? result.first[0].toString() : 'Unknown';

      await connection.close();

      return ConnectionResult(
        success: true,
        message: 'Connected successfully to MySQL\nVersion: $version',
      );
      */
    } catch (e) {
      return ConnectionResult(
        success: false,
        message: 'MySQL connection failed: ${e.toString()}',
      );
    }
  }

  // Get database tables
  Future<List<String>> getTables() async {
    if (!_isConnected) {
      throw Exception('Database not connected');
    }

    // For web environment, return mock tables
    if (kIsWeb) {
      return ['users', 'products', 'orders']; // Mock table names
    }

    try {
      List<List<dynamic>> results;

      if (_currentDbType == 'PostgreSQL') {
        results = await query(
            "SELECT tablename FROM pg_catalog.pg_tables WHERE schemaname = 'public'"
        );
      } else if (_currentDbType == 'MySQL') {
        results = await query("SHOW TABLES");
      } else {
        throw Exception('Unsupported database type');
      }

      return results.map((row) => row[0].toString()).toList();
    } catch (e) {
      print('Error getting tables: $e');
      rethrow;
    }
  }

  // Get table columns
  Future<List<Map<String, dynamic>>> getTableColumns(String tableName) async {
    if (!_isConnected) {
      throw Exception('Database not connected');
    }

    // For web environment, return mock columns
    if (kIsWeb) {
      return [
        {'name': 'id', 'type': 'integer', 'nullable': false, 'default': null},
        {'name': 'name', 'type': 'text', 'nullable': true, 'default': null},
        {'name': 'created_at', 'type': 'timestamp', 'nullable': true, 'default': null},
      ];
    }

    try {
      List<List<dynamic>> results;

      if (_currentDbType == 'PostgreSQL') {
        results = await query('''
          SELECT column_name, data_type, is_nullable, column_default
          FROM information_schema.columns 
          WHERE table_name = @tableName AND table_schema = 'public'
          ORDER BY ordinal_position
        ''', {'tableName': tableName});

        return results.map((row) => {
          'name': row[0],
          'type': row[1],
          'nullable': row[2] == 'YES',
          'default': row[3],
        }).toList();
      } else if (_currentDbType == 'MySQL') {
        results = await query("DESCRIBE $tableName");

        return results.map((row) => {
          'name': row[0],
          'type': row[1],
          'nullable': row[2] == 'YES',
          'default': row[4],
        }).toList();
      } else {
        throw Exception('Unsupported database type');
      }
    } catch (e) {
      print('Error getting table columns: $e');
      rethrow;
    }
  }
}

// Database configuration model
class DatabaseConfig {
  final String type;
  final String host;
  final int port;
  final String database;
  final String username;
  final String password;
  final bool useSSL;
  final int timeoutSeconds;
  final String? charset;
  final Map<String, dynamic>? additionalParams;

  DatabaseConfig({
    required this.type,
    required this.host,
    required this.port,
    required this.database,
    required this.username,
    required this.password,
    this.useSSL = false,
    this.timeoutSeconds = 30,
    this.charset,
    this.additionalParams,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'host': host,
      'port': port,
      'database': database,
      'username': username,
      'password': password,
      'useSSL': useSSL,
      'timeoutSeconds': timeoutSeconds,
      'charset': charset,
      'additionalParams': additionalParams,
    };
  }

  factory DatabaseConfig.fromMap(Map<String, dynamic> map) {
    return DatabaseConfig(
      type: map['type'] ?? 'PostgreSQL',
      host: map['host'] ?? '',
      port: map['port'] ?? 5432,
      database: map['database'] ?? '',
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      useSSL: map['useSSL'] ?? false,
      timeoutSeconds: map['timeoutSeconds'] ?? 30,
      charset: map['charset'],
      additionalParams: map['additionalParams'],
    );
  }
}

// Connection result model
class ConnectionResult {
  final bool success;
  final String message;
  final String? errorCode;
  final Exception? exception;

  ConnectionResult({
    required this.success,
    required this.message,
    this.errorCode,
    this.exception,
  });
}