import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled/services/persistence_service.dart';
import 'package:untitled/services/chat_service.dart';
import 'package:untitled/theme/app_colors.dart';

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${this.substring(1)}";
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final PersistenceService _persistence = PersistenceService();
  final ChatService _chatService = ChatService();
  bool _isDarkMode = false;
  bool _autoConnect = true;
  bool _notifications = true;
  String _selectedLanguage = 'English';
  String _selectedTheme = 'Auto';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final isDark = await _persistence.isDarkMode();
    final prefs = await SharedPreferences.getInstance();
    
    setState(() {
      _isDarkMode = isDark;
      _autoConnect = prefs.getBool('auto_connect') ?? true;
      _notifications = prefs.getBool('notifications') ?? true;
      _selectedLanguage = prefs.getString('language') ?? 'English';
      _selectedTheme = prefs.getString('theme') ?? 'Auto';
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isDarkMode ? const Color(0xFF111827) : const Color(0xFFF8FFF8),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
        foregroundColor: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSection(
                    'Appearance',
                    [
                      _buildThemeSetting(),
                      _buildLanguageSetting(),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    'Connection',
                    [
                      _buildAutoConnectSetting(),
                      _buildBackendSettings(),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    'Notifications',
                    [
                      _buildNotificationSetting(),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    'Data & Privacy',
                    [
                      _buildDataSettings(),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildSection(
                    'About',
                    [
                      _buildAboutSettings(),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isDarkMode ? const Color(0xFF374151) : Colors.grey.shade200,
            ),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildThemeSetting() {
    return _buildSettingTile(
      icon: Icons.palette,
      title: 'Theme',
      subtitle: _selectedTheme,
      trailing: DropdownButton<String>(
        value: _selectedTheme,
        underline: Container(),
        items: ['Auto', 'Light', 'Dark'].map((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
        onChanged: (String? newValue) async {
          if (newValue != null) {
            setState(() {
              _selectedTheme = newValue;
            });
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('theme', newValue);
            
            // Apply theme
            if (newValue == 'Dark') {
              await _persistence.setDarkMode(true);
              setState(() {
                _isDarkMode = true;
              });
            } else if (newValue == 'Light') {
              await _persistence.setDarkMode(false);
              setState(() {
                _isDarkMode = false;
              });
            }
          }
        },
      ),
    );
  }



  Widget _buildLanguageSetting() {
    return _buildSettingTile(
      icon: Icons.language,
      title: 'Language',
      subtitle: _selectedLanguage,
      trailing: DropdownButton<String>(
        value: _selectedLanguage,
        underline: Container(),
        items: ['English', 'Spanish', 'French', 'German'].map((String value) {
          return DropdownMenuItem<String>(
            value: value,
            child: Text(value),
          );
        }).toList(),
        onChanged: (String? newValue) async {
          if (newValue != null) {
            setState(() {
              _selectedLanguage = newValue;
            });
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('language', newValue);
          }
        },
      ),
    );
  }

  Widget _buildAutoConnectSetting() {
    return _buildSettingTile(
      icon: Icons.wifi,
      title: 'Auto-connect to Backend',
      subtitle: 'Automatically connect to backend on app start',
      trailing: Switch(
        value: _autoConnect,
        onChanged: (bool value) async {
          setState(() {
            _autoConnect = value;
          });
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('auto_connect', value);
        },
      ),
    );
  }

  Widget _buildBackendSettings() {
    return _buildSettingTile(
      icon: Icons.settings,
      title: 'Backend Configuration',
      subtitle: 'Configure backend connection settings',
      trailing: IconButton(
        icon: const Icon(Icons.arrow_forward_ios),
        onPressed: () {
          // Show backend configuration dialog
          _showBackendConfigDialog();
        },
      ),
    );
  }

  Widget _buildNotificationSetting() {
    return _buildSettingTile(
      icon: Icons.notifications,
      title: 'Push Notifications',
      subtitle: 'Receive notifications for new messages',
      trailing: Switch(
        value: _notifications,
        onChanged: (bool value) async {
          setState(() {
            _notifications = value;
          });
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('notifications', value);
        },
      ),
    );
  }

  Widget _buildDataSettings() {
    return Column(
      children: [
        _buildSettingTile(
          icon: Icons.delete_outline,
          title: 'Clear Chat History',
          subtitle: 'Delete all conversation data',
          trailing: IconButton(
            icon: const Icon(Icons.arrow_forward_ios),
            onPressed: () {
              _showClearDataDialog();
            },
          ),
        ),
        _buildDivider(),
        _buildSettingTile(
          icon: Icons.download,
          title: 'Export Data',
          subtitle: 'Export your conversations and settings',
          trailing: IconButton(
            icon: const Icon(Icons.arrow_forward_ios),
            onPressed: () {
              _showExportDialog();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAboutSettings() {
    return Column(
      children: [
        _buildSettingTile(
          icon: Icons.info_outline,
          title: 'App Version',
          subtitle: '1.0.0',
          trailing: const SizedBox.shrink(),
        ),
        _buildDivider(),
        _buildSettingTile(
          icon: Icons.description,
          title: 'Terms of Service',
          subtitle: 'Read our terms and conditions',
          trailing: IconButton(
            icon: const Icon(Icons.arrow_forward_ios),
            onPressed: () {
              _showTermsDialog();
            },
          ),
        ),
        _buildDivider(),
        _buildSettingTile(
          icon: Icons.privacy_tip,
          title: 'Privacy Policy',
          subtitle: 'Learn about our privacy practices',
          trailing: IconButton(
            icon: const Icon(Icons.arrow_forward_ios),
            onPressed: () {
              _showPrivacyDialog();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (_isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50)).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50),
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 14,
          color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
        ),
      ),
      trailing: trailing,
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      color: _isDarkMode ? Colors.grey.shade700 : Colors.grey.shade200,
      indent: 72,
    );
  }

  void _showBackendConfigDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backend Configuration'),
        content: const Text('Backend configuration options will be available here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Data'),
        content: const Text('This will permanently delete all your conversations and settings. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _clearAllData();
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Data'),
        content: const Text('Export feature coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terms of Service'),
        content: const Text('Terms of service will be displayed here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const Text('Privacy policy will be displayed here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _persistence.clearAllData();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All data cleared successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
} 