import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled/services/chat_service.dart';
import 'package:untitled/services/persistence_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final PersistenceService _persistence = PersistenceService();
  final ChatService _chatService = ChatService();
  bool _isDarkMode = false;
  String? _currentDatabase;
  List<Map<String, dynamic>> _conversationStats = [];
  List<Map<String, dynamic>> _databaseStats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    final isDark = await _persistence.isDarkMode();
    final prefs = await SharedPreferences.getInstance();
    final dbName = prefs.getString('db_name');
    final keys = await _persistence.getConversationKeys();
    
    // Generate sample analytics data
    final conversationStats = _generateConversationStats(keys.length);
    final databaseStats = _generateDatabaseStats();
    
    setState(() {
      _isDarkMode = isDark;
      _currentDatabase = dbName;
      _conversationStats = conversationStats;
      _databaseStats = databaseStats;
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> _generateConversationStats(int totalConversations) {
    return [
      {'label': 'Total Conversations', 'value': totalConversations, 'color': const Color(0xFF4CAF50)},
      {'label': 'This Week', 'value': (totalConversations * 0.3).round(), 'color': const Color(0xFF2196F3)},
      {'label': 'This Month', 'value': (totalConversations * 0.7).round(), 'color': const Color(0xFFFF9800)},
      {'label': 'Database Queries', 'value': (totalConversations * 0.4).round(), 'color': const Color(0xFF9C27B0)},
    ];
  }

  List<Map<String, dynamic>> _generateDatabaseStats() {
    return [
      {'label': 'Jan', 'value': 65, 'color': const Color(0xFF4CAF50)},
      {'label': 'Feb', 'value': 78, 'color': const Color(0xFF2196F3)},
      {'label': 'Mar', 'value': 92, 'color': const Color(0xFFFF9800)},
      {'label': 'Apr', 'value': 85, 'color': const Color(0xFF9C27B0)},
      {'label': 'May', 'value': 88, 'color': const Color(0xFFE91E63)},
      {'label': 'Jun', 'value': 95, 'color': const Color(0xFF00BCD4)},
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isDarkMode ? const Color(0xFF111827) : const Color(0xFFF8FFF8),
      appBar: AppBar(
        title: const Text('Analytics'),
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
                  _buildOverviewCard(),
                  const SizedBox(height: 24),
                  _buildConversationStats(),
                  const SizedBox(height: 24),
                  _buildDatabaseChart(),
                  const SizedBox(height: 24),
                  _buildQuickInsights(),
                ],
              ),
            ),
    );
  }

  Widget _buildOverviewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isDarkMode 
            ? [const Color(0xFF10B981), const Color(0xFF34D399)]
            : [const Color(0xFF2E7D32), const Color(0xFF4CAF50)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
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
              Icon(
                Icons.analytics,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Text(
                'Analytics Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Conversations',
                  _conversationStats.isNotEmpty ? _conversationStats[0]['value'].toString() : '0',
                  Icons.chat_bubble_outline,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatItem(
                  'Database',
                  _currentDatabase ?? 'Not connected',
                  Icons.storage,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              color: Colors.white.withValues(alpha: 0.8),
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildConversationStats() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Conversation Statistics',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.5,
          ),
          itemCount: _conversationStats.length,
          itemBuilder: (context, index) {
            final stat = _conversationStats[index];
            return _buildStatCard(stat);
          },
        ),
      ],
    );
  }

  Widget _buildStatCard(Map<String, dynamic> stat) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(12),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: stat['color'].withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.trending_up,
                  color: stat['color'],
                  size: 16,
                ),
              ),
              const Spacer(),
              Text(
                stat['value'].toString(),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            stat['label'],
            style: TextStyle(
              fontSize: 14,
              color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatabaseChart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Database Activity',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 300,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isDarkMode ? const Color(0xFF374151) : Colors.grey.shade200,
            ),
          ),
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawHorizontalLine: true,
                drawVerticalLine: false,
                horizontalInterval: 20,
                getDrawingHorizontalLine: (value) {
                  return FlLine(
                    color: _isDarkMode ? Colors.grey.shade700 : Colors.grey.shade200,
                    strokeWidth: 1,
                  );
                },
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (double value, TitleMeta meta) {
                      if (value.toInt() < _databaseStats.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _databaseStats[value.toInt()]['label'],
                            style: TextStyle(
                              color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        );
                      }
                      return Container();
                    },
                    reservedSize: 32,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (double value, TitleMeta meta) {
                      return Text(
                        '${value.toInt()}',
                        style: TextStyle(
                          color: _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      );
                    },
                    reservedSize: 40,
                  ),
                ),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(
                  color: _isDarkMode ? Colors.grey.shade700 : Colors.grey.shade200,
                  width: 1,
                ),
              ),
              minX: 0,
              maxX: (_databaseStats.length - 1).toDouble(),
              minY: 0,
              maxY: 100,
              lineBarsData: [
                LineChartBarData(
                  spots: _databaseStats.asMap().entries.map((entry) {
                    return FlSpot(entry.key.toDouble(), entry.value['value'].toDouble());
                  }).toList(),
                  isCurved: true,
                  gradient: LinearGradient(
                    colors: [
                      _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50),
                      _isDarkMode ? const Color(0xFF10B981) : const Color(0xFF2E7D32),
                    ],
                  ),
                  barWidth: 4,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      return FlDotCirclePainter(
                        radius: 4,
                        color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF4CAF50),
                        strokeWidth: 2,
                        strokeColor: _isDarkMode ? const Color(0xFF1F2937) : Colors.white,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickInsights() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Insights',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 16),
        _buildInsightCard(
          icon: Icons.trending_up,
          title: 'Growing Usage',
          description: 'Your conversation activity has increased by 25% this month',
          color: const Color(0xFF4CAF50),
        ),
        const SizedBox(height: 12),
        _buildInsightCard(
          icon: Icons.storage,
          title: 'Database Connected',
          description: _currentDatabase != null 
            ? 'Connected to $_currentDatabase database'
            : 'No database currently connected',
          color: _currentDatabase != null ? const Color(0xFF2196F3) : const Color(0xFFF44336),
        ),
        const SizedBox(height: 12),
        _buildInsightCard(
          icon: Icons.analytics,
          title: 'Query Performance',
          description: 'Average query response time: 2.3 seconds',
          color: const Color(0xFFFF9800),
        ),
      ],
    );
  }

  Widget _buildInsightCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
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
                              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: color,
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
              ],
            ),
          ),
        ],
      ),
    );
  }
} 