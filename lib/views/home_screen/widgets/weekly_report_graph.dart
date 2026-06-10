import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class WeeklyReportGraph extends StatefulWidget {
  const WeeklyReportGraph({super.key});

  @override
  State<WeeklyReportGraph> createState() => _WeeklyReportGraphState();
}

class _WeeklyReportGraphState extends State<WeeklyReportGraph> {
  int selectedDay = 3; // Thursday selected by default

  final List<Map<String, dynamic>> weekData = [
    {'day': 'Mon', 'value': 45.0},
    {'day': 'Tue', 'value': 70.0},
    {'day': 'Wed', 'value': 40.0},
    {'day': 'Thu', 'value': 90.0},
    {'day': 'Fri', 'value': 55.0},
    {'day': 'Sat', 'value': 75.0},
    {'day': 'Sun', 'value': 35.0},
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth > 600;
        final barWidth = isTablet ? 40.0 : 26.0;
        final selectedBarWidth = isTablet ? 44.0 : 30.0;
        final fontSize = isTablet ? 13.0 : 11.0;

        return BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: 100,
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  return BarTooltipItem(
                    '${weekData[groupIndex]['day']}\n${rod.toY.toInt()}',
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              show: true,
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= weekData.length)
                      return const Text('');
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        weekData[index]['day'],
                        style: TextStyle(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w500,
                          color: selectedDay == index
                              ? Colors.blue
                              : Colors.grey[600],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: List.generate(
              weekData.length,
              (index) => BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: weekData[index]['value'] as double,
                    width: selectedDay == index ? selectedBarWidth : barWidth,
                    color: selectedDay == index
                        ? const Color(0xFF2563EB)
                        : AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(isTablet ? 8 : 6),
                  ),
                ],
              ),
            ),
          ),
          swapAnimationDuration: const Duration(milliseconds: 300),
          swapAnimationCurve: Curves.easeInOut,
        );
      },
    );
  }
}
