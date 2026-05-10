import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/hive_service.dart';
import '../utils/category_utils.dart';
import '../utils/currency_utils.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  int _touchedPieIndex = -1;

  static const List<String> _monthNames = [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  static const List<String> _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        child: StreamBuilder<dynamic>(
          stream: HiveService.watchExpenses(),
          builder: (context, _) {
            final categoryTotals = HiveService.getCategoryTotalsThisMonth();
            final dailyTotals = HiveService.getDailyTotals(7);
            final monthlyTotals = HiveService.getMonthlyTotals(6);
            final totalThisMonth = HiveService.getTotalSpentThisMonth();

            return SingleChildScrollView(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 24, bottom: 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Analytics',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Month spending: ${CurrencyUtils.format(totalThisMonth)}',
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  const SizedBox(height: 24),

                  // ── Pie Chart ──────────────────────────────────────────────
                  _SectionCard(
                    title: 'Category Breakdown',
                    subtitle: 'This month',
                    child: categoryTotals.isEmpty
                        ? const _EmptyChart(message: 'No expenses this month')
                        : Column(
                            children: [
                              SizedBox(
                                height: 220,
                                child: PieChart(
                                  PieChartData(
                                    sectionsSpace: 3,
                                    centerSpaceRadius: 50,
                                    pieTouchData: PieTouchData(
                                      touchCallback: (event, response) {
                                        setState(() {
                                          _touchedPieIndex = response?.touchedSection?.touchedSectionIndex ?? -1;
                                        });
                                      },
                                    ),
                                    sections: _buildPieSections(categoryTotals, totalThisMonth),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                children: categoryTotals.entries.toList().asMap().entries.map((entry) {
                                  final i = entry.key;
                                  final cat = entry.value.key;
                                  final color = CategoryUtils.getCategoryColor(cat);
                                  final pct = totalThisMonth > 0 ? (entry.value.value / totalThisMonth * 100) : 0;
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$cat (${pct.toStringAsFixed(0)}%)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: i == _touchedPieIndex ? FontWeight.w700 : FontWeight.w400,
                                          color: const Color(0xFF333333),
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 16),

                  // ── Bar Chart ─────────────────────────────────────────────
                  _SectionCard(
                    title: 'Daily Spending',
                    subtitle: 'Last 7 days',
                    child: SizedBox(
                      height: 200,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: _maxOf(dailyTotals) * 1.3 + 1,
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                return BarTooltipItem(
                                  CurrencyUtils.format(rod.toY),
                                  const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  final day = (dailyTotals[value.toInt()]['date'] as DateTime);
                                  final weekday = day.weekday; // 1=Mon..7=Sun
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(_dayNames[weekday - 1], style: const TextStyle(fontSize: 11, color: Color(0xFF666666))),
                                  );
                                },
                                reservedSize: 24,
                              ),
                            ),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: _maxOf(dailyTotals) / 4 + 1,
                            getDrawingHorizontalLine: (v) => const FlLine(color: Color(0xFFe5e7eb), strokeWidth: 1),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: dailyTotals.asMap().entries.map((entry) {
                            final total = (entry.value['total'] as double);
                            return BarChartGroupData(
                              x: entry.key,
                              barRods: [
                                BarChartRodData(
                                  toY: total,
                                  color: const Color(0xFF667eea),
                                  width: 18,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(6),
                                    topRight: Radius.circular(6),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Line Chart ────────────────────────────────────────────
                  _SectionCard(
                    title: 'Monthly Trend',
                    subtitle: 'Last 6 months',
                    child: SizedBox(
                      height: 200,
                      child: LineChart(
                        LineChartData(
                          minY: 0,
                          maxY: _maxOfMonthly(monthlyTotals) * 1.3 + 1,
                          lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (spots) => spots.map((spot) {
                                return LineTooltipItem(
                                  CurrencyUtils.format(spot.y),
                                  const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                );
                              }).toList(),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 24,
                                getTitlesWidget: (value, meta) {
                                  final idx = value.toInt();
                                  if (idx < 0 || idx >= monthlyTotals.length) return const SizedBox();
                                  final month = monthlyTotals[idx]['month'] as DateTime;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(_monthNames[month.month], style: const TextStyle(fontSize: 11, color: Color(0xFF666666))),
                                  );
                                },
                              ),
                            ),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (v) => const FlLine(color: Color(0xFFe5e7eb), strokeWidth: 1),
                          ),
                          borderData: FlBorderData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: monthlyTotals.asMap().entries.map((e) {
                                return FlSpot(e.key.toDouble(), (e.value['total'] as double));
                              }).toList(),
                              isCurved: true,
                              color: const Color(0xFF764ba2),
                              barWidth: 3,
                              dotData: const FlDotData(show: true),
                              belowBarData: BarAreaData(
                                show: true,
                                color: const Color(0xFF764ba2).withOpacity(0.15),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections(Map<String, double> totals, double totalMonth) {
    final entries = totals.entries.toList();
    return entries.asMap().entries.map((entry) {
      final i = entry.key;
      final cat = entry.value.key;
      final value = entry.value.value;
      final pct = totalMonth > 0 ? value / totalMonth * 100 : 0.0;
      final isTouched = i == _touchedPieIndex;
      return PieChartSectionData(
        color: CategoryUtils.getCategoryColor(cat),
        value: value,
        title: isTouched ? '${pct.toStringAsFixed(1)}%' : '',
        radius: isTouched ? 70 : 60,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }

  double _maxOf(List<Map<String, dynamic>> data) =>
      data.fold(0.0, (m, e) => (e['total'] as double) > m ? (e['total'] as double) : m);

  double _maxOfMonthly(List<Map<String, dynamic>> data) =>
      data.fold(0.0, (m, e) => (e['total'] as double) > m ? (e['total'] as double) : m);
}

// ─────────────────────────── helpers ──────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF333333))),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF666666))),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Center(child: Text(message, style: const TextStyle(color: Color(0xFF999999)))),
    );
  }
}
