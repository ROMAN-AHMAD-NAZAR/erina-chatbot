import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:untitled/helpers/responsive_helper.dart';
import 'package:untitled/theme/app_colors.dart';

class ChatChartWidget extends StatelessWidget {
  final Map<String, dynamic> chartData;
  final bool isDarkMode;

  const ChatChartWidget({
    Key? key, 
    required this.chartData,
    this.isDarkMode = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.getColorScheme(isDarkMode);
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    // Dynamic sizing based on screen size
    final chartHeight = ResponsiveHelper.getResponsiveChartHeight(context);
    final padding = ResponsiveHelper.getResponsivePaddingValue(context);
    final borderRadius = ResponsiveHelper.getResponsiveBorderRadius(context).topLeft.x;

    return Container(
      margin: EdgeInsets.only(top: ResponsiveHelper.getResponsiveSpacing(context)),
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: colors['surface']!,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: colors['border']!,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colors['shadow']!.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chart title
          if (chartData['title'] != null) ...[
            Row(
              children: [
                Icon(
                  _getChartIcon(chartData['chart_type'] ?? 'bar'),
                  color: colors['primary']!,
                  size: ResponsiveHelper.getResponsiveIconSize(context, mobile: 18, tablet: 20, desktop: 22),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    chartData['title'],
                    style: TextStyle(
                      color: colors['text']!,
                      fontWeight: FontWeight.bold,
                      fontSize: ResponsiveHelper.getResponsiveFontSize(context, mobile: 14, tablet: 16, desktop: 18),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: ResponsiveHelper.getResponsiveSpacing(context)),
          ],
          
          // Chart content
          SizedBox(
            height: chartHeight,
            child: _buildChart(context),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(BuildContext context) {
    final String chartType = chartData['chart_type'] ?? 'unsupported';
    final List<dynamic> data = chartData['chart_data'] ?? [];

    if (data.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bar_chart_outlined,
              size: 48,
              color: AppColors.getColorScheme(isDarkMode)['textMuted']!,
            ),
            const SizedBox(height: 16),
            Text(
              'No data available for chart',
              style: TextStyle(
                color: AppColors.getColorScheme(isDarkMode)['textMuted']!,
                fontSize: ResponsiveHelper.getResponsiveFontSize(context),
              ),
            ),
          ],
        ),
      );
    }

    switch (chartType) {
      case 'bar_revenue':
      case 'bar':
        return _buildResponsiveBarChart(context, data.cast<Map<String, dynamic>>());
      case 'line_performance':
      case 'line':
        return _buildResponsiveLineChart(context, data.cast<Map<String, dynamic>>());
      case 'pie':
        return _buildResponsivePieChart(context, data.cast<Map<String, dynamic>>());
      case 'area':
        return _buildResponsiveAreaChart(context, data.cast<Map<String, dynamic>>());
      default:
        return _buildResponsiveBarChart(context, data.cast<Map<String, dynamic>>());
    }
  }

  IconData _getChartIcon(String chartType) {
    switch (chartType.toLowerCase()) {
      case 'bar':
      case 'bar_revenue':
        return Icons.bar_chart;
      case 'pie':
        return Icons.pie_chart;
      case 'line':
      case 'line_performance':
        return Icons.show_chart;
      case 'area':
        return Icons.area_chart;
      default:
        return Icons.analytics;
    }
  }

  // --- Responsive Bar Chart ---
  Widget _buildResponsiveBarChart(BuildContext context, List<Map<String, dynamic>> data) {
    final colors = AppColors.getColorScheme(isDarkMode);
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    
    final double maxValue = data.fold(0.0, (prev, element) {
      final value = element['value'] as num;
      return value > prev ? value.toDouble() : prev;
    });

    final barWidth = ResponsiveHelper.getResponsiveChartBarWidth(context);
    final fontSize = ResponsiveHelper.getResponsiveChartFontSize(context);
    final reservedSize = ResponsiveHelper.getResponsiveChartReservedSize(context);

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxValue * 1.2,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => colors['primary']!,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final item = data[group.x.toInt()];
              return BarTooltipItem(
                '${item['label'] ?? item['month']}\n',
                TextStyle(
                  color: Colors.white, 
                  fontWeight: FontWeight.bold, 
                  fontSize: fontSize + 2
                ),
                children: <TextSpan>[
                  TextSpan(
                    text: '${item['value']}',
                    style: TextStyle(
                      color: Colors.white, 
                      fontSize: fontSize, 
                      fontWeight: FontWeight.w500
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: reservedSize,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value.toInt() >= data.length) return const Text('');
                final text = data[value.toInt()]['label'] ?? data[value.toInt()]['month'] ?? '';
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: 8.0,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: colors['textMuted']!,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: isMobile ? 45.0 : isTablet ? 50.0 : 55.0,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value == 0 || value >= maxValue * 1.2) return const SizedBox.shrink();
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: colors['textMuted']!,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxValue / 5,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colors['border']!.withOpacity(0.3),
            strokeWidth: 1,
          ),
        ),
        barGroups: data.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: (item['value'] as num).toDouble(),
                color: _getChartColor(index),
                width: barWidth,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: maxValue * 1.2,
                  color: colors['border']!.withOpacity(0.1),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // --- Responsive Line Chart ---
  Widget _buildResponsiveLineChart(BuildContext context, List<Map<String, dynamic>> data) {
    final colors = AppColors.getColorScheme(isDarkMode);
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    
    final fontSize = ResponsiveHelper.getResponsiveChartFontSize(context);
    final reservedSize = ResponsiveHelper.getResponsiveChartReservedSize(context);

    final spots = data.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), (entry.value['value'] as num).toDouble());
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colors['border']!.withOpacity(0.3),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: reservedSize,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= data.length) return const Text('');
                final text = data[value.toInt()]['label'] ?? data[value.toInt()]['employee'] ?? '';
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: colors['textMuted']!,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: isMobile ? 45.0 : isTablet ? 50.0 : 55.0,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: colors['textMuted']!,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: _getChartColor(0),
            barWidth: ResponsiveHelper.getResponsiveChartLineWidth(context),
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                radius: ResponsiveHelper.getResponsiveChartDotRadius(context),
                color: _getChartColor(0),
                strokeWidth: 2,
                strokeColor: colors['surface']!,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: _getChartColor(0).withOpacity(0.1),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colors['primary']!,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((touchedSpot) {
                final item = data[touchedSpot.x.toInt()];
                return LineTooltipItem(
                  '${item['label'] ?? item['employee']}\n',
                  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize + 2,
                  ),
                  children: <TextSpan>[
                    TextSpan(
                      text: '${item['value']}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  // --- Responsive Pie Chart ---
  Widget _buildResponsivePieChart(BuildContext context, List<Map<String, dynamic>> data) {
    final colors = AppColors.getColorScheme(isDarkMode);
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    
    final fontSize = ResponsiveHelper.getResponsiveChartFontSize(context);
    final radius = isMobile ? 80.0 : isTablet ? 100.0 : 120.0;

    final sections = data.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      return PieChartSectionData(
        color: _getChartColor(index),
        value: (item['value'] as num).toDouble(),
        title: '${item['label']}',
        radius: radius,
        titleStyle: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: radius * 0.3,
        sectionsSpace: 2,
        pieTouchData: PieTouchData(
          enabled: true,
          touchCallback: (FlTouchEvent event, pieTouchResponse) {
            // Handle touch events if needed
          },
        ),
      ),
    );
  }

  // --- Responsive Area Chart ---
  Widget _buildResponsiveAreaChart(BuildContext context, List<Map<String, dynamic>> data) {
    final colors = AppColors.getColorScheme(isDarkMode);
    final isMobile = ResponsiveHelper.isMobile(context);
    final isTablet = ResponsiveHelper.isTablet(context);
    
    final fontSize = ResponsiveHelper.getResponsiveChartFontSize(context);
    final reservedSize = ResponsiveHelper.getResponsiveChartReservedSize(context);

    final spots = data.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), (entry.value['value'] as num).toDouble());
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colors['border']!.withOpacity(0.3),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: reservedSize,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= data.length) return const Text('');
                final text = data[value.toInt()]['label'] ?? '';
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: colors['textMuted']!,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: isMobile ? 45.0 : isTablet ? 50.0 : 55.0,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: colors['textMuted']!,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: _getChartColor(2),
            barWidth: ResponsiveHelper.getResponsiveChartLineWidth(context, mobile: 2, tablet: 3, desktop: 4),
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _getChartColor(2).withOpacity(0.6),
                  _getChartColor(2).withOpacity(0.1),
                ],
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colors['primary']!,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((touchedSpot) {
                final item = data[touchedSpot.x.toInt()];
                return LineTooltipItem(
                  '${item['label']}\n',
                  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: fontSize + 2,
                  ),
                  children: <TextSpan>[
                    TextSpan(
                      text: '${item['value']}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  // --- Chart Color Palette ---
  Color _getChartColor(int index) {
    final colors = AppColors.getColorScheme(isDarkMode);
    final chartColors = [
      colors['primary']!,
      colors['accent']!,
      colors['info']!,
      colors['success']!,
      colors['warning']!,
      colors['error']!,
    ];
    return chartColors[index % chartColors.length];
  }
}