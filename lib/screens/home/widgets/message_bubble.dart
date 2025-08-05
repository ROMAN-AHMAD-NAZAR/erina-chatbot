// lib/widgets/message_bubble.dart

// Beautiful Message Bubble with Green and White Theme

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:untitled/models/chat_message.dart';
import 'dart:math' as math;
import 'package:untitled/widgets/chat_chart_widget.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final Map<String, Color> colorScheme;
  final bool isDesktop;
  final bool isDarkMode;

  const MessageBubble({
    super.key,
    required this.message,
    required this.colorScheme,
    this.isDesktop = false,
    this.isDarkMode = false,
  });

  // Get the colorful chart colors from AppTheme
  List<Color> get _chartColors {
    // Use the colorful palette from AppTheme
    return const [
      Color(0xFF9B59B6), // Purple
      Color(0xFF5DADE2), // Blue
      Color(0xFF48C9B0), // Teal
      Color(0xFFF5B041), // Orange
      Color(0xFF58D68D), // Green
      Color(0xFFF4D03F), // Yellow
      Color(0xFFEC7063), // Red
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final isError = message.role == 'error';
    final isTemp = message.isTemp ?? false;

    // Enhanced empty message detection
    final hasValidText = message.text.trim().isNotEmpty;
    final hasValidUIComponent = message.uiComponent != null && message.uiComponent is Map<String, dynamic>;

    // Skip rendering if no valid content (except for temporary thinking indicators)
    if (!isTemp && !hasValidText && !hasValidUIComponent) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: EdgeInsets.symmetric(
        vertical: 8,
        horizontal: isDesktop ? 16 : 8,
      ),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) _buildAvatar(isError),
          const SizedBox(width: 12),
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * (isDesktop ? 0.6 : 0.8),
              ),
              decoration: _buildBubbleDecoration(isUser, isError),
              child: _buildBubbleContent(isUser, isError, isTemp, context),
            ),
          ),
          const SizedBox(width: 12),
          if (isUser) _buildAvatar(false),
        ],
      ),
    );
  }

  Widget _buildAvatar(bool isError) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isError
            ? colorScheme['error']!
            : colorScheme['primary']!,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: colorScheme['shadow']!,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        isError ? Icons.error : Icons.smart_toy,
        color: Colors.white,
        size: 20,
      ),
    );
  }

  BoxDecoration _buildBubbleDecoration(bool isUser, bool isError) {
    if (isError) {
      return BoxDecoration(
        color: colorScheme['error']!.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme['error']!,
          width: 1,
        ),
      );
    }

    if (isUser) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme['primary']!,
            colorScheme['primaryLight']!,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme['primary']!.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      );
    }

    return BoxDecoration(
      color: colorScheme['surface']!,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: colorScheme['border']!,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: colorScheme['shadow']!,
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
    );
  }

  // --- ENHANCEMENT: Corrected bubble content logic with error handling ---
  Widget _buildBubbleContent(bool isUser, bool isError, bool isTemp, BuildContext context) {
    try {
      Color textColor = isError
          ? colorScheme['error']!
          : isUser
          ? Colors.white
          : colorScheme['text']!;

      if (isTemp) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: _buildThinkingIndicator(textColor),
        );
      }

      // Debug: Log the message structure
      debugPrint('🔍 Message text: "${message.text}"');
      debugPrint('🔍 UI Component: ${message.uiComponent}');
      if (message.uiComponent != null) {
        debugPrint('🔍 UI Component type: ${message.uiComponent!.runtimeType}');
        debugPrint('🔍 UI Component keys: ${message.uiComponent!.keys.toList()}');
      }

      // This is the main fix. We now build the content directly without trying to parse anything.
      // The content is a Column containing the text message and the UI component if they exist.
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Display the text part of the message if it's not empty
            if (message.text.trim().isNotEmpty) ...[
              _buildFormattedText(message.text, textColor),
              // Add spacing only if there is a UI component below it
              if (message.uiComponent != null) const SizedBox(height: 16),
            ],
            // Display the UI component (table/chart) if it exists
            if (message.uiComponent != null) ...[
              _buildUIComponent(message.uiComponent!, textColor, context),
            ],
          ],
        ),
      );
    } catch (e) {
      debugPrint('❌ Error building bubble content: $e');
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Text(
          'Error displaying message: $e',
          style: TextStyle(
            color: colorScheme['error']!,
            fontSize: 12,
          ),
        ),
      );
    }
  }

  Widget _buildThinkingIndicator(Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(textColor),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Thinking...',
          style: TextStyle(
            color: textColor,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildFormattedText(String text, Color textColor) {
    return SelectableText(
      text,
      style: TextStyle(
        color: textColor,
        fontSize: isDesktop ? 16 : 14,
        height: 1.5,
      ),
    );
  }

  Widget _buildUIComponent(Map<String, dynamic> component, Color textColor, BuildContext context) {
    try {
      final componentType = component['component_type'] as String? ?? '';

      switch (componentType) {
        case 'table':
          return _buildTable(component, textColor, context);
        case 'chart':
          return _buildChart(component, textColor, context);
        case 'list':
          return _buildList(component, textColor, context);
        default:
        // If component type is unknown, try to display its data as a string for debugging
          return Text(
            "Unknown UI Component: ${jsonEncode(component)}",
            style: TextStyle(color: Colors.red, fontSize: 12),
          );
      }
    } catch (e) {
      debugPrint('❌ Error building UI component: $e');
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: colorScheme['error']!.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colorScheme['error']!),
        ),
        child: Text(
          'Error displaying component: $e',
          style: TextStyle(
            color: colorScheme['error']!,
            fontSize: 12,
          ),
        ),
      );
    }
  }

  Widget _buildTable(Map<String, dynamic> component, Color textColor, BuildContext context) {
    try {
      final headers = component['headers'] as List<dynamic>? ?? [];
      final rows = component['rows'] as List<dynamic>? ?? [];

      if (headers.isEmpty || rows.isEmpty) return const SizedBox.shrink();

      return Container(
        margin: const EdgeInsets.only(top: 12),
        decoration: BoxDecoration(
          color: colorScheme['surfaceLight']!,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme['border']!,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme['shadow']!.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
                child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingTextStyle: TextStyle(
              color: _chartColors[4], // Green from chart colors
              fontWeight: FontWeight.bold,
              fontSize: isDesktop ? 14 : 12,
            ),
            dataTextStyle: TextStyle(
              color: textColor,
              fontSize: isDesktop ? 13 : 11,
            ),
            headingRowColor: MaterialStateProperty.all(
              _chartColors[4].withOpacity(0.1), // Green with opacity
            ),
            dataRowColor: MaterialStateProperty.resolveWith<Color?>(
                  (Set<MaterialState> states) {
                if (states.contains(MaterialState.selected)) {
                  return _chartColors[4].withOpacity(0.2); // Green with opacity
                }
                return null;
              },
            ),
            columnSpacing: 20, // Increased spacing between columns
            horizontalMargin: 16, // Increased margin
            columns: headers.map((header) => DataColumn(
              label: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                constraints: const BoxConstraints(minWidth: 80), // Minimum column width
                child: Text(
                  header.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _chartColors[4], // Green from chart colors
                    fontWeight: FontWeight.bold,
                    fontSize: isDesktop ? 14 : 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )).toList(),
            rows: rows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value as List<dynamic>;
              return DataRow(
                color: MaterialStateProperty.all(
                  index.isEven
                      ? colorScheme['surfaceLight']!
                      : colorScheme['surfaceLight']!.withOpacity(0.8),
                ),
                cells: row.map((cell) => DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    constraints: const BoxConstraints(minWidth: 80), // Minimum cell width
                    child: Text(
                      cell.toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textColor,
                        fontSize: isDesktop ? 13 : 11,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )).toList(),
              );
            }).toList(),
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ Error building table: $e');
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: colorScheme['error']!.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colorScheme['error']!),
        ),
        child: Text(
          'Error displaying table: $e',
          style: TextStyle(
            color: colorScheme['error']!,
            fontSize: 12,
          ),
        ),
      );
    }
  }

  Widget _buildChart(Map<String, dynamic> component, Color textColor, BuildContext context) {
    try {
      final chartType = component['chart_type'] as String? ?? 'bar';
      final title = component['title'] as String? ?? '';
      final data = component['data'] as List<dynamic>? ?? [];

      if (data.isEmpty) return const SizedBox.shrink();

      // Use the improved ChatChartWidget
      return ChatChartWidget(
        chartData: {
          'chart_type': chartType,
          'title': title,
          'chart_data': data,
        },
        isDarkMode: isDarkMode,
      );
    } catch (e) {
      debugPrint('❌ Error building chart: $e');
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: colorScheme['error']!.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colorScheme['error']!),
        ),
        child: Text(
          'Error displaying chart: $e',
          style: TextStyle(
            color: colorScheme['error']!,
            fontSize: 12,
          ),
        ),
      );
    }
  }

  IconData _getChartIcon(String chartType) {
    switch (chartType.toLowerCase()) {
      case 'bar':
        return Icons.bar_chart;
      case 'pie':
        return Icons.pie_chart;
      case 'line':
        return Icons.show_chart;
      case 'area':
        return Icons.area_chart;
      default:
        return Icons.analytics;
    }
  }

  Widget _buildChartWidget(String chartType, List<dynamic> data, Color textColor) {
    switch (chartType.toLowerCase()) {
      case 'bar':
        return _buildBarChart(data, textColor);
      case 'pie':
        return _buildPieChart(data, textColor);
      case 'line':
        return _buildLineChart(data, textColor);
      case 'area':
        return _buildAreaChart(data, textColor);
      default:
        return _buildBarChart(data, textColor);
    }
  }

  Widget _buildBarChart(List<dynamic> data, Color textColor) {
    // Use the colorful chart colors from AppTheme
    final List<Color> colors = _chartColors;

    final barGroups = data.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value as Map<String, dynamic>;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: (item['value'] as num).toDouble(),
            color: colors[index % colors.length],
            width: 16, // Reduced width to prevent overlap
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: data.fold<double>(0, (max, item) =>
                  math.max(max, (item['value'] as num).toDouble())
              ) * 1.2,
              color: colorScheme['border']!.withOpacity(0.1),
            ),
          ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: data.fold<double>(0, (max, item) =>
            math.max(max, (item['value'] as num).toDouble())
        ) * 1.2,
        barGroups: barGroups,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => _chartColors[0], // Purple from chart colors
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final item = data[group.x.toInt()] as Map<String, dynamic>;
              return BarTooltipItem(
                '${item['label']}\n',
                TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14
                ),
                children: <TextSpan>[
                  TextSpan(
                    text: '${item['value']}',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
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
              reservedSize: 40, // Increased space for labels
              getTitlesWidget: (value, meta) {
                if (value.toInt() < data.length) {
                  final item = data[value.toInt()] as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      item['label']?.toString() ?? '',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 11, // Slightly larger font
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 50, // Increased space for Y-axis labels
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: textColor,
                    fontSize: 11, // Slightly larger font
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
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colorScheme['border']!,
            strokeWidth: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart(List<dynamic> data, Color textColor) {
    // Use the colorful chart colors from AppTheme
    final List<Color> colors = _chartColors;

    final sections = data.asMap().entries.map((entry) {
      final index = entry.key;
      final map = entry.value as Map<String, dynamic>;
      return PieChartSectionData(
        color: colors[index % colors.length],
        value: (map['value'] as num).toDouble(),
        title: '${map['label']}',
        radius: 60,
        titleStyle: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      );
    }).toList();

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 2,
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, pieTouchResponse) {
            // Handle touch events if needed
          },
        ),
      ),
    );
  }

  Widget _buildLineChart(List<dynamic> data, Color textColor) {
    final spots = data.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value as Map<String, dynamic>;
      return FlSpot(index.toDouble(), (item['value'] as num).toDouble());
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colorScheme['border']!,
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() < data.length) {
                  final item = data[value.toInt()] as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      item['label']?.toString() ?? '',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 10,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: textColor,
                    fontSize: 10,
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
            color: _chartColors[1], // Blue from chart colors
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                radius: 4,
                color: _chartColors[1], // Blue from chart colors
                strokeWidth: 2,
                strokeColor: Colors.white,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: _chartColors[1].withOpacity(0.1), // Blue with opacity
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colorScheme['primary']!,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((touchedSpot) {
                final item = data[touchedSpot.x.toInt()] as Map<String, dynamic>;
                return LineTooltipItem(
                  '${item['label']}\n',
                  TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14
                  ),
                  children: <TextSpan>[
                    TextSpan(
                      text: '${item['value']}',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500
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

  Widget _buildAreaChart(List<dynamic> data, Color textColor) {
    final spots = data.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value as Map<String, dynamic>;
      return FlSpot(index.toDouble(), (item['value'] as num).toDouble());
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) => FlLine(
            color: colorScheme['border']!,
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() < data.length) {
                  final item = data[value.toInt()] as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      item['label']?.toString() ?? '',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 10,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    color: textColor,
                    fontSize: 10,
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
            color: _chartColors[2], // Teal from chart colors
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: false,
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _chartColors[2].withOpacity(0.3), // Teal with opacity
                  _chartColors[2].withOpacity(0.1), // Teal with opacity
                ],
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => _chartColors[0], // Purple from chart colors
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((touchedSpot) {
                final item = data[touchedSpot.x.toInt()] as Map<String, dynamic>;
                return LineTooltipItem(
                  '${item['label']}\n',
                  TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14
                  ),
                  children: <TextSpan>[
                    TextSpan(
                      text: '${item['value']}',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500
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

  Widget _buildList(Map<String, dynamic> component, Color textColor, BuildContext context) {
    final items = component['items'] as List<dynamic>? ?? [];

    if (items.isEmpty) return Container();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme['surfaceLight']!,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorScheme['border']!,
          width: 1,
        ),
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: colorScheme['border']!,
                  width: index < items.length - 1 ? 1 : 0,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _chartColors[0], // Purple from chart colors
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.toString(),
                    style: TextStyle(
                      color: textColor,
                      fontSize: isDesktop ? 14 : 13,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}