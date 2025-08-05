import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled/screens/analytics_screen.dart';
import 'package:untitled/screens/database_connection_screen.dart';
import 'package:untitled/screens/home/home_screen.dart';
import 'package:untitled/screens/settings_screen.dart';
import 'package:untitled/services/chat_service.dart';
import 'package:untitled/services/persistence_service.dart';
import 'package:untitled/helpers/responsive_helper.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final PersistenceService _persistence = PersistenceService();
  final ChatService _chatService = ChatService();
  bool _isDarkMode = false;
  bool _isBackendConnected = false;
  String? _currentDatabase;
  int _totalConversations = 0;



  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    final isDark = await _persistence.isDarkMode();
    final keys = await _persistence.getConversationKeys();
    final prefs = await SharedPreferences.getInstance();
    final dbName = prefs.getString('db_name');
    
    setState(() {
      _isDarkMode = isDark;
      _totalConversations = keys.length;
      _currentDatabase = dbName;
    });

    // Test backend connection
    final connectionInfo = await _chatService.getConnectionInfo();
    setState(() {
      _isBackendConnected = connectionInfo['isConnected'] ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final responsivePadding = ResponsiveHelper.getResponsivePaddingValue(context);
    
    return Scaffold(
      backgroundColor: _isDarkMode ? const Color(0xFF111827) : const Color(0xFFF8FFF8),
      appBar: AppBar(
        title: Text(
          'Erina Dashboard',
          style: TextStyle(
            fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 18, tablet: 20, desktop: 22),
          ),
        ),
        backgroundColor: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
        foregroundColor: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _isDarkMode ? Icons.light_mode : Icons.dark_mode,
              size: ResponsiveHelper.getResponsiveIconSize(context),
            ),
            onPressed: _toggleTheme,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: ResponsiveHelper.getResponsivePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(),
              SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 20, tablet: 24, desktop: 28)),
              _buildQuickActions(),
              SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 20, tablet: 24, desktop: 28)),
              _buildStatusCards(),
              SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 20, tablet: 24, desktop: 28)),
              _buildFeatureCards(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    return ResponsiveHelper.getResponsiveContainer(
      context: context,
      child: Container(
        width: double.infinity,
        padding: ResponsiveHelper.getResponsivePadding(context),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _isDarkMode 
              ? [const Color(0xFF10B981), const Color(0xFF34D399)]
              : [const Color(0xFF2E7D32), const Color(0xFF4CAF50)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: ResponsiveHelper.getResponsiveBorderRadius(context, mobile: 12, tablet: 14, desktop: 16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: isDesktop ? 35 : isTablet ? 30 : 25,
                  backgroundColor: Colors.white,
                  child: Text(
                    'E',
                    style: TextStyle(
                      color: _isDarkMode ? const Color(0xFF10B981) : const Color(0xFF2E7D32),
                      fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 20, tablet: 24, desktop: 28),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: ResponsiveHelper.getResponsiveSpacing(context)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome to Erina',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 20, tablet: 24, desktop: 28),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 2, tablet: 4, desktop: 6)),
                      Text(
                        'Your AI-powered database assistant',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 14, tablet: 16, desktop: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 18, tablet: 20, desktop: 22),
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
          ),
        ),
        SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context)),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: ResponsiveHelper.getResponsiveGridCrossAxisCount(context),
          crossAxisSpacing: ResponsiveHelper.getResponsiveSpacing(context),
          mainAxisSpacing: ResponsiveHelper.getResponsiveSpacing(context),
          childAspectRatio: isDesktop ? 1.5 : isTablet ? 1.3 : 1.2,
          children: [
            _buildActionCard(
              icon: Icons.chat_bubble_outline,
              title: 'Start Chat',
              subtitle: 'Begin a new conversation',
              color: const Color(0xFF4CAF50),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HomePage()),
              ),
            ),
            _buildActionCard(
              icon: Icons.storage,
              title: 'Database',
              subtitle: 'Connect to your database',
              color: const Color(0xFF2196F3),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EnhancedDatabaseConnectPage()),
              ),
            ),
            _buildActionCard(
              icon: Icons.analytics_outlined,
              title: 'Analytics',
              subtitle: 'View insights & reports',
              color: const Color(0xFFFF9800),
              onTap: () => _showAnalytics(),
            ),
            _buildActionCard(
              icon: Icons.settings,
              title: 'Settings',
              subtitle: 'Configure your preferences',
              color: const Color(0xFF9C27B0),
              onTap: () => _showSettings(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    return InkWell(
      onTap: onTap,
      borderRadius: ResponsiveHelper.getResponsiveBorderRadius(context),
      child: Container(
        padding: ResponsiveHelper.getResponsivePadding(context),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
          borderRadius: ResponsiveHelper.getResponsiveBorderRadius(context),
          border: Border.all(
            color: _isDarkMode ? const Color(0xFF374151) : Colors.grey.shade200,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(isDesktop ? 16 : isTablet ? 14 : 12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: ResponsiveHelper.getResponsiveBorderRadius(context, mobile: 6, tablet: 8, desktop: 8),
              ),
              child: Icon(
                icon,
                color: color,
                size: ResponsiveHelper.getResponsiveIconSize(context, mobile: 24, tablet: 28, desktop: 32),
              ),
            ),
            SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context)),
            Text(
              title,
              style: TextStyle(
                fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 12, tablet: 14, desktop: 16),
                fontWeight: FontWeight.bold,
                color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context, mobile: 2, tablet: 4, desktop: 6)),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 10, tablet: 11, desktop: 12),
                color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCards() {
    final isMobile = ResponsiveHelper.isMobile(context);
    final responsivePadding = ResponsiveHelper.getResponsivePaddingValue(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'System Status',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 16),
        isMobile 
          ? Column(
              children: [
                _buildStatusCard(
                  icon: Icons.cloud_done,
                  title: 'Backend',
                  status: _isBackendConnected ? 'Connected' : 'Disconnected',
                  isOnline: _isBackendConnected,
                ),
                SizedBox(height: responsivePadding),
                _buildStatusCard(
                  icon: Icons.storage,
                  title: 'Database',
                  status: _currentDatabase ?? 'Not connected',
                  isOnline: _currentDatabase != null,
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: _buildStatusCard(
                    icon: Icons.cloud_done,
                    title: 'Backend',
                    status: _isBackendConnected ? 'Connected' : 'Disconnected',
                    isOnline: _isBackendConnected,
                  ),
                ),
                SizedBox(width: responsivePadding),
                Expanded(
                  child: _buildStatusCard(
                    icon: Icons.storage,
                    title: 'Database',
                    status: _currentDatabase ?? 'Not connected',
                    isOnline: _currentDatabase != null,
                  ),
                ),
              ],
            ),
      ],
    );
  }

  Widget _buildStatusCard({
    required IconData icon,
    required String title,
    required String status,
    required bool isOnline,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOnline 
            ? (_isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50))
            : (_isDarkMode ? const Color(0xFFF87171) : const Color(0xFFF44336)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: isOnline 
                  ? (_isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50))
                  : (_isDarkMode ? const Color(0xFFF87171) : const Color(0xFFF44336)),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            status,
            style: TextStyle(
              fontSize: 12,
              color: isOnline 
                ? (_isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50))
                : (_isDarkMode ? const Color(0xFFF87171) : const Color(0xFFF44336)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Features',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 16),
        _buildFeatureCard(
          icon: Icons.chat_bubble_outline,
          title: 'AI Chat',
          description: 'Intelligent conversations with your AI assistant',
          stats: '$_totalConversations conversations',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          ),
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          icon: Icons.storage,
          title: 'Database Queries',
          description: 'Ask questions about your data in natural language',
          stats: _currentDatabase ?? 'No database connected',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EnhancedDatabaseConnectPage()),
          ),
        ),
        const SizedBox(height: 12),
        _buildFeatureCard(
          icon: Icons.analytics,
          title: 'Data Analytics',
          description: 'Generate charts and insights from your data',
          stats: 'Visual reports available',
          onTap: () => _showAnalytics(),
        ),
      ],
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
    required String stats,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isDarkMode ? const Color(0xFF374151) : Colors.grey.shade200,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (_isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50)).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stats,
                    style: TextStyle(
                      fontSize: 12,
                      color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  void _toggleTheme() async {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
    await _persistence.setDarkMode(_isDarkMode);
  }

  void _showAnalytics() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
    );
  }

  void _showSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }
} 