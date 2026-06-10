import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/reports_screens/analysis_report_screen/controller/analysis_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/analysis_report_screen/model/GetAllDatewiseAnalysisReport_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class AnalysisReportScreen extends StatefulWidget {
  const AnalysisReportScreen({super.key});

  @override
  State<AnalysisReportScreen> createState() => _AnalysisReportScreenState();
}

class _AnalysisReportScreenState extends State<AnalysisReportScreen> {
  late DateTime selectedDate;
  late List<DateTime> weekDates;
  int? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();
    _calculateWeekDates();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final branchController = Provider.of<BranchController>(context, listen: false);
      if (branchController.branches.isEmpty) {
        await branchController.getBranches(context: context);
      }
      if (branchController.branches.isNotEmpty && mounted) {
        setState(() {
          _selectedBranchId = branchController.branches.first.id;
        });
      }
      _fetchAnalysisReport();
    });
  }

  void _fetchAnalysisReport() {
    final formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate);
    context.read<AnalysisReportController>().fetchAllDatewiseAnalysisReport(
      context: context,
      date: formattedDate,
      branchId: _selectedBranchId,
    );
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      selectedDate = date;
      _calculateWeekDates();
    });
    _fetchAnalysisReport();
  }

  // Toggle selection within week selector without recalculating week dates
  void _onWeekDayTapped(DateTime date) {
    setState(() {
      selectedDate = date;
    });
    _fetchAnalysisReport();
  }

  void _calculateWeekDates() {
    // Show 7 days: selected date and 6 previous days
    weekDates = List.generate(7, (index) => selectedDate.subtract(Duration(days: index)));
  }

  Color _getTrendColor(List<FlSpot> spots) {
    if (spots.isEmpty) return AppColors.lightPurple;
    final firstValue = spots.first.y;
    final lastValue = spots.last.y;
    return lastValue >= firstValue ? AppColors.lightPurple : AppColors.lightRed;
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryBlueColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primaryTextColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      _onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final bool isTablet = size.shortestSide >= 600;
    final double hPad = isTablet ? 32.0 : width * 0.05;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Analysis Reports',
        showBackButton: true,
        actions: [
          Consumer<BranchController>(
            builder: (context, branchController, _) {
              if (branchController.branches.isEmpty) {
                return const SizedBox.shrink();
              }
              return Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedBranchId,
                    isDense: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.primaryBlueColor, size: 18),
                    selectedItemBuilder: (_) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.store_rounded,
                                size: 16, color: AppColors.primaryBlueColor),
                            const SizedBox(width: 4),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        );
                      }).toList();
                    },
                    items: branchController.branches.map((branch) {
                      return DropdownMenuItem<int>(
                        value: branch.id,
                        child: Text(
                          branch.branchName ?? 'Branch',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedBranchId = value;
                      });
                      _fetchAnalysisReport();
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    body: RefreshIndicator(
        onRefresh: () async {
          _fetchAnalysisReport();
        },
        color: AppColors.primaryBlueColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: height * 0.015,
              horizontal: hPad,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: height * 0.02,
              children: [
                // Week day selector
                _buildWeekSelector(context),

                // Metrics row
                _buildMetricsRow(context),

                // Monthly Performance
                _buildMonthlyPerformance(context),

                // Category-wise Sales
                // _buildCategoryWiseSales(context),

                SizedBox(height: height * 0.02),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWeekSelector(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    final dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final shortDayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final selectedDayName = dayNames[selectedDate.weekday - 1];
    final selectedDay = selectedDate.day;
    final selectedMonth = selectedDate.month;
    final selectedYear = selectedDate.year;

    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: EdgeInsets.symmetric(
        vertical: height * 0.015,
        horizontal: width * 0.03,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: height * 0.01,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 20,
                color: AppColors.primaryTextColor,
              ),
              SizedBox(width: width * 0.02),
              AppText(
                text: selectedDayName,
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              SizedBox(width: width * 0.01),
              AppText(
                text:
                    '$selectedDay ${_getMonthName(selectedMonth)} $selectedYear',
                style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
              ),
              Spacer(),
              GestureDetector(
                onTap: () => _selectDate(context),
                child: Icon(
                  Icons.arrow_forward,
                  size: 20,
                  color: AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: height * 0.008),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: width * 0.025,
              children: List.generate(7, (index) {
                final date = weekDates[index];
                final isSelected =
                    date.day == selectedDate.day &&
                    date.month == selectedDate.month &&
                    date.year == selectedDate.year;
                
                // Get short day name based on actual date's weekday (1=Mon, 7=Sun)
                final dayShortName = shortDayNames[date.weekday - 1];

                return Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryBlueColor
                        : AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: GestureDetector(
                      onTap: () {
                        _onWeekDayTapped(date);
                      },
                      child: Container(
                        width: width * 0.1,
                        child: Column(
                          spacing: height * 0.005,
                          children: [
                            AppText(
                              text: "●",
                              style: appTextStyle(
                                16,
                                FontWeight.w700,
                                isSelected ? Colors.white : AppColors.lightGrey,
                              ),
                            ),
                            AppText(
                              text: dayShortName,
                              style: appTextStyle(
                                14,
                                FontWeight.w600,
                                isSelected
                                    ? Colors.white
                                    : AppColors.mediumGrey,
                              ),
                            ),
                            Center(
                              child: AppText(
                                text: '${date.day}',
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  isSelected
                                      ? Colors.white
                                      : AppColors.mediumGrey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  Widget _buildMetricsRow(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Consumer<AnalysisReportController>(
      builder: (context, controller, child) {
        final reportData = controller.getAllDatewiseAnalysisReport.isNotEmpty
            ? controller.getAllDatewiseAnalysisReport.first
            : null;

        final totalSales = reportData?.totalSales;
        final profitMargin = reportData?.profitMargin;

        // Build spots for Total Sales graph
        List<FlSpot> totalSalesSpots = [];
        if (totalSales?.graphData != null && totalSales!.graphData!.isNotEmpty) {
          for (int i = 0; i < totalSales.graphData!.length; i++) {
            totalSalesSpots.add(FlSpot(i.toDouble(), totalSales.graphData![i].value ?? 0));
          }
        } else {
          totalSalesSpots = [FlSpot(0, 0), FlSpot(1, 0)];
        }

        // Build spots for Profit Margin graph
        List<FlSpot> profitMarginSpots = [];
        if (profitMargin?.graphData != null && profitMargin!.graphData!.isNotEmpty) {
          for (int i = 0; i < profitMargin.graphData!.length; i++) {
            profitMarginSpots.add(FlSpot(i.toDouble(), profitMargin.graphData![i].value ?? 0));
          }
        } else {
          profitMarginSpots = [FlSpot(0, 0), FlSpot(1, 0)];
        }

        // Format amounts
        String formatAmount(double? amount) {
          if (amount == null) return '₹0';
          return '₹${NumberFormat('#,##,###').format(amount.toInt())}';
        }

        // Format percentage change
        String formatChange(int? percentage) {
          if (percentage == null) return '0%';
          return percentage >= 0 ? '+$percentage%' : '$percentage%';
        }

        final totalSalesChange = totalSales?.percentageVsLastQuarter ?? 0;
        final profitMarginChange = profitMargin?.percentageVsLastQuarter ?? 0;

        return Row(
          spacing: width * 0.03,
          children: [
            Expanded(
              child: _buildMetricCard(
                context: context,
                title: 'Total Sales',
                value: formatAmount(totalSales?.amount),
                change: formatChange(totalSales?.percentageVsLastQuarter),
                changeLabel: 'vs last quarter',
                changeColor: totalSalesChange >= 0 ? AppColors.green : Colors.red,
                spots: totalSalesSpots,
                graphData: totalSales?.graphData,
              ),
            ),
            Expanded(
              child: _buildMetricCard(
                context: context,
                title: 'Profit Margin',
                value: formatAmount(profitMargin?.amount),
                change: formatChange(profitMargin?.percentageVsLastQuarter),
                changeLabel: 'vs last quarter',
                changeColor: profitMarginChange >= 0 ? AppColors.green : Colors.red,
                spots: profitMarginSpots,
                graphData: profitMargin?.graphData,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMetricCard({
    required BuildContext context,
    required String title,
    required String value,
    required String change,
    required String changeLabel,
    required Color changeColor,
    required List<FlSpot> spots,
    List<GraphDatum>? graphData,
  }) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final bool isTablet = size.shortestSide >= 600;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        vertical: isTablet ? 20.0 : height * 0.015,
        horizontal: isTablet ? 20.0 : width * 0.03,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: height * 0.01,
        children: [
          AppText(
            text: title,
            style: appTextStyle(isTablet ? 14 : 13, FontWeight.w500, AppColors.mediumGrey),
          ),
          AppText(
            text: value,
            style: appTextStyle(
              isTablet ? 22 : 18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          Row(
            spacing: width * 0.01,
            children: [
              AppText(
                text: change,
                style: appTextStyle(12, FontWeight.w600, changeColor),
              ),
              AppText(
                text: changeLabel,
                style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
              ),
            ],
          ),

          Container(
            height: isTablet ? 220.0 : height * 0.18,
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: EdgeInsets.all(isTablet ? 16.0 : width * 0.03),
            child: InteractiveLineChart(spots: spots, graphData: graphData),
          ),

          // Last 7 days data
          if (graphData != null && graphData.isNotEmpty)
            _buildLast7DaysData(context, graphData),
        ],
      ),
    );
  }

  Widget _buildLast7DaysData(BuildContext context, List<GraphDatum> graphData) {
    final height = MediaQuery.of(context).size.height;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: AppColors.lightGrey.withOpacity(0.5), height: 1),
        SizedBox(height: height * 0.01),
        AppText(
          text: 'Last 7 Days',
          style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
        ),
      ],
    );
  }

  Widget _buildChartsRow(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Row(
      spacing: width * 0.03,
      children: [
        Expanded(
          child: Container(
            height: height * 0.18,
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: 0,
                ),
              ],
            ),
            padding: EdgeInsets.all(width * 0.03),
            child: Builder(
              builder: (context) {
                final spots = const [
                  FlSpot(0, 1.5),
                  FlSpot(1, 2.2),
                  FlSpot(2, 1.8),
                  FlSpot(3, 2.8),
                  FlSpot(4, 2),
                  FlSpot(5, 2.3),
                  FlSpot(6, 1.2),
                ];
                return LineChartWidget(spots: spots);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyPerformance(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    // Colors for monthly performance items
    final performanceColors = [
      AppColors.primaryBlueColor,
      AppColors.green,
      Colors.amber,
      Colors.purple,
      Colors.orange,
      Colors.teal,
    ];

    return Consumer<AnalysisReportController>(
      builder: (context, controller, child) {
        final reportData = controller.getAllDatewiseAnalysisReport.isNotEmpty
            ? controller.getAllDatewiseAnalysisReport.first
            : null;

        final monthlyPerformance = reportData?.monthlyPerformance ?? [];

        // Format amount for display
        String formatAmount(double? amount) {
          if (amount == null) return '₹0';
          return '₹${NumberFormat('#,##,###').format(amount.toInt())}';
        }

        // Calculate percentages for donut chart
        double totalAmount = 0;
        for (var item in monthlyPerformance) {
          totalAmount += item.amount ?? 0;
        }

        List<String> percentages = [];
        for (var item in monthlyPerformance) {
          if (totalAmount > 0) {
            final percentage = ((item.amount ?? 0) / totalAmount * 100).toInt();
            percentages.add('$percentage%');
          } else {
            percentages.add('0%');
          }
        }

        // Ensure at least 3 percentages for the donut chart
        while (percentages.length < 3) {
          percentages.add('0%');
        }

        return Container(
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
                spreadRadius: 0,
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(
            vertical: height * 0.02,
            horizontal: width * 0.04,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: height * 0.015,
            children: [
              AppText(
                text: 'Monthly Performance',
                style: appTextStyle(
                  16,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: height * 0.01,
                      children: monthlyPerformance.isEmpty
                          ? [
                              _buildPerformanceItem(
                                context: context,
                                value: '₹0',
                                month: 'No Data',
                                color: AppColors.lightGrey,
                              ),
                            ]
                          : monthlyPerformance
                              .take(3)
                              .toList()
                              .asMap()
                              .entries
                              .map((entry) {
                                final index = entry.key;
                                final item = entry.value;
                                return _buildPerformanceItem(
                                  context: context,
                                  value: formatAmount(item.amount),
                                  month: item.monthName ?? 'Unknown',
                                  color: performanceColors[index % performanceColors.length],
                                );
                              })
                              .toList(),
                    ),
                  ),
                  SizedBox(width: width * 0.02),
                  SizedBox(
                    height: height * 0.16,
                    width: width * 0.3,
                    child: DonutChartWidget(percentages: percentages.take(3).toList()),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPerformanceItem({
    required BuildContext context,
    required String value,
    required String month,
    required Color color,
  }) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: height * 0.003,
      children: [
        AppText(
          text: value,
          style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
        ),
        Row(
          spacing: width * 0.01,
          children: [
            Container(
              height: 8,
              width: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            AppText(
              text: month,
              style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
            ),
          ],
        ),
      ],
    );
  }

  Color _getPercentageColor(String percentage) {
    if (percentage.startsWith('+')) {
      return AppColors.green;
    } else if (percentage.startsWith('-')) {
      return Colors.red;
    } else {
      return AppColors.lightGrey;
    }
  }

  Widget _buildCategoryWiseSales(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        vertical: height * 0.015,
        horizontal: width * 0.04,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: height * 0.008,
              children: [
                AppText(
                  text: 'Category-wise Sales',
                  style: appTextStyle(
                    16,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
                AppText(
                  text: 'Total Sales',
                  style: appTextStyle(
                    13,
                    FontWeight.w500,
                    AppColors.mediumGrey,
                  ),
                ),
                Row(
                  spacing: width * 0.01,
                  children: [
                    AppText(
                      text: '₹6,05,000',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    AppText(
                      text: '+12%',
                      style: appTextStyle(14, FontWeight.w600, AppColors.green),
                    ),
                    Icon(Icons.trending_up, color: AppColors.green, size: 16),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward,
            color: AppColors.primaryTextColor,
            size: 24,
          ),
        ],
      ),
    );
  }
}

// Donut Chart Widget
class DonutChartWidget extends StatelessWidget {
  final List<String> percentages;

  const DonutChartWidget({super.key, required this.percentages});

  double _extractPercentageValue(String percentage) {
    // Extract numeric value from percentage string (e.g., "+15%" -> 15.0)
    String numStr = percentage.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(numStr) ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final percentageValues = percentages
        .map((p) => _extractPercentageValue(p))
        .toList();
    return CustomPaint(
      painter: DonutChartPainter(percentages: percentageValues),
    );
  }
}

// Interactive Line Chart with touch to show amount and date
class InteractiveLineChart extends StatefulWidget {
  final List<FlSpot> spots;
  final List<GraphDatum>? graphData;
  final Color? customColor;

  const InteractiveLineChart({
    super.key,
    required this.spots,
    this.graphData,
    this.customColor,
  });

  @override
  State<InteractiveLineChart> createState() => _InteractiveLineChartState();
}

class _InteractiveLineChartState extends State<InteractiveLineChart> {
  int? touchedIndex;

  Color _getTrendColor() {
    if (widget.spots.isEmpty) return AppColors.lightPurple;
    final firstValue = widget.spots.first.y;
    final lastValue = widget.spots.last.y;
    return widget.customColor ??
        (lastValue >= firstValue ? AppColors.lightPurple : AppColors.lightRed);
  }

  @override
  Widget build(BuildContext context) {
    final trendColor = _getTrendColor();
    
    return Column(
      children: [
        Expanded(
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: false),
              titlesData: FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              lineTouchData: LineTouchData(
                enabled: true,
                touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
                  if (response != null && response.lineBarSpots != null && response.lineBarSpots!.isNotEmpty) {
                    setState(() {
                      touchedIndex = response.lineBarSpots!.first.spotIndex;
                    });
                  } else if (event is FlTapUpEvent || event is FlPanEndEvent) {
                    // Keep showing the last touched point
                  }
                },
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (touchedSpot) => AppColors.primaryBlueColor,
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      return LineTooltipItem(
                        '₹${NumberFormat('#,##,###').format(spot.y.toInt())}',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    }).toList();
                  },
                ),
                handleBuiltInTouches: true,
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: widget.spots,
                  isCurved: true,
                  color: trendColor,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      return FlDotCirclePainter(
                        radius: index == touchedIndex ? 6 : 3,
                        color: index == touchedIndex ? trendColor : trendColor.withOpacity(0.5),
                        strokeWidth: index == touchedIndex ? 2 : 0,
                        strokeColor: Colors.white,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: trendColor.withOpacity(0.2),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Show date at bottom when touched
        if (touchedIndex != null && widget.graphData != null && touchedIndex! < widget.graphData!.length)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: AppText(
              text: _getDateLabel(touchedIndex!),
              style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
            ),
          ),
      ],
    );
  }

  String _getDateLabel(int index) {
    if (widget.graphData == null || index >= widget.graphData!.length) {
      return '';
    }
    final item = widget.graphData![index];
    if (item.date != null) {
      return '${item.dayName ?? DateFormat('EEE').format(item.date!)} ${item.date!.day} ${DateFormat('MMM').format(item.date!)}';
    }
    return item.dayName ?? '';
  }
}

// Custom painter for donut chart
class LineChartWidget extends StatelessWidget {
  final List<FlSpot> spots;
  final Color? customColor;

  const LineChartWidget({super.key, required this.spots, this.customColor});

  Color _getTrendColor() {
    if (spots.isEmpty) return AppColors.lightPurple;
    final firstValue = spots.first.y;
    final lastValue = spots.last.y;
    return customColor ??
        (lastValue >= firstValue ? AppColors.lightPurple : AppColors.lightRed);
  }

  @override
  Widget build(BuildContext context) {
    final trendColor = _getTrendColor();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: trendColor,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: trendColor.withOpacity(0.2),
            ),
          ),
        ],
      ),
    );
  }
}

// Custom painter for donut chart
class DonutChartPainter extends CustomPainter {
  final List<double> percentages;

  DonutChartPainter({required this.percentages});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Different radii for nested donuts
    final radiusOuter = size.width / 2;
    final radiusMiddle = size.width / 2.8;
    final radiusInner = size.width / 4.2;

    // Fixed colors for each ring
    final ringColors = [
      AppColors.primaryBlueColor,
      Colors.yellow,
      AppColors.green,
    ];
    final radii = [radiusOuter, radiusMiddle, radiusInner];
    final lightGreyPaint = Paint()
      ..color = AppColors.lightGrey
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;

    // Draw each ring
    for (int i = 0; i < 3; i++) {
      final percentage = i < percentages.length ? percentages[i] : 0.0;
      final radius = radii[i];
      final color = ringColors[i];

      // Calculate sweep angle based on percentage (full circle = 2π, so percentage/100 * 2π)
      final sweepAngle = (percentage / 100) * 6.28; // 6.28 ≈ 2π

      final coloredPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8;

      // Draw the full circle in light grey first
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -1.57, // Start from top
        6.28, // Full circle
        false,
        lightGreyPaint,
      );

      // Draw the colored portion based on percentage
      if (percentage > 0) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          -1.57, // Start from top
          sweepAngle, // Sweep based on percentage
          false,
          coloredPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
