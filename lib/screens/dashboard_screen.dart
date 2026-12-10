import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../providers/task_provider.dart';
import '../providers/auth_provider.dart';
import '../services/statistics_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    final total = taskProvider.tasks.length;
    final completed = taskProvider.completedTasks.length;
    final pending = taskProvider.pendingTasks.length;
    final highPriority = taskProvider.tasks.where((t) => t.priority == 'High').length;
    final completionRate = total == 0 ? 0.0 : (completed / total) * 100;

    // Real weekly data from StatisticsService
    final weeklyData = StatisticsService().getWeeklyChartData();
    final completedPerDay = weeklyData['completed'] ?? List.filled(7, 0.0);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Gradient App Bar ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 160,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Analytics',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 18)),
                  Text('Hello, ${authProvider.userName ?? 'User'} 👋',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: Colors.white70)),
                ],
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primary, primary.withValues(alpha: 0.6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Summary Cards ────────────────────────────────────
                _buildSummaryCards(context, completed, pending, highPriority, primary),
                const SizedBox(height: 24),

                // ── Productivity Score ────────────────────────────────
                _buildProductivityScore(context, completionRate, primary, isDark),
                const SizedBox(height: 24),

                // ── Task Distribution Pie Chart ───────────────────────
                Text('Task Distribution',
                    style: GoogleFonts.inter(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                _buildPieChart(context, completed, pending, primary, isDark),
                const SizedBox(height: 24),

                // ── Weekly Productivity Bar Chart ─────────────────────
                Text('Weekly Completions',
                    style: GoogleFonts.inter(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                _buildBarChart(context, completedPerDay, primary, isDark),
                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ── Summary stat cards ───────────────────────────────────────────────────

  Widget _buildSummaryCards(BuildContext context, int completed, int pending,
      int high, Color primary) {
    return Row(
      children: [
        _statCard(context, 'Done', completed.toString(),
            Icons.task_alt_rounded, Colors.green),
        const SizedBox(width: 10),
        _statCard(context, 'Pending', pending.toString(),
            Icons.pending_actions_rounded, Colors.orange),
        const SizedBox(width: 10),
        _statCard(context, 'Urgent', high.toString(),
            Icons.priority_high_rounded, Colors.redAccent),
      ],
    );
  }

  Widget _statCard(BuildContext context, String label, String value,
      IconData icon, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: isDark ? 0.18 : 0.12),
              color.withValues(alpha: isDark ? 0.08 : 0.04),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 8),
            Text(value,
                style: GoogleFonts.inter(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color)),
            Text(label,
                style: GoogleFonts.inter(
                    fontSize: 11,
                    color: color.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  // ── Productivity score card ──────────────────────────────────────────────

  Widget _buildProductivityScore(BuildContext context, double rate,
      Color primary, bool isDark) {
    final scoreColor = rate >= 70
        ? Colors.green
        : rate >= 40
            ? Colors.orange
            : Colors.redAccent;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [primary, primary.withValues(alpha: 0.65)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: primary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: rate / 100,
                  strokeWidth: 7,
                  backgroundColor: Colors.white24,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(scoreColor),
                ),
              ),
              Text('${rate.round()}%',
                  style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Productivity Score',
                    style: GoogleFonts.inter(
                        color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 4),
                Text(
                  rate >= 70
                      ? 'Excellent work! 🏆'
                      : rate >= 40
                          ? 'Good progress! 💪'
                          : 'Keep going! ⚡',
                  style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18),
                ),
                const SizedBox(height: 6),
                Text('Based on your task completion rate.',
                    style: GoogleFonts.inter(
                        color: Colors.white60, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Pie chart ────────────────────────────────────────────────────────────

  Widget _buildPieChart(BuildContext context, int completed, int pending,
      Color primary, bool isDark) {
    if (completed == 0 && pending == 0) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: primary.withValues(alpha: 0.1)),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.pie_chart_outline,
                  size: 48, color: primary.withValues(alpha: 0.3)),
              const SizedBox(height: 8),
              Text('No tasks yet',
                  style: GoogleFonts.inter(
                      color: Colors.grey, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.grey.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: isDark
                ? Colors.white12
                : Colors.grey.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 50,
                sections: [
                  if (completed > 0)
                    PieChartSectionData(
                      value: completed.toDouble(),
                      color: Colors.green,
                      title: '$completed',
                      radius: 55,
                      titleStyle: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 13),
                    ),
                  if (pending > 0)
                    PieChartSectionData(
                      value: pending.toDouble(),
                      color: Colors.orange,
                      title: '$pending',
                      radius: 55,
                      titleStyle: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 13),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(Colors.green, 'Completed ($completed)'),
              const SizedBox(width: 24),
              _legendDot(Colors.orange, 'Pending ($pending)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }

  // ── Bar chart using real weekly data ─────────────────────────────────────

  Widget _buildBarChart(BuildContext context, List<double> completedPerDay,
      Color primary, bool isDark) {
    final now = DateTime.now();
    final dayLabels = List.generate(
        7, (i) => DateFormat('E').format(now.subtract(Duration(days: 6 - i))));

    final maxY = completedPerDay.fold<double>(0, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.grey.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: isDark
                ? Colors.white12
                : Colors.grey.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Text('Tasks completed each day',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500)),
          ),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: maxY < 1 ? 5 : maxY + 2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${rod.toY.round()} tasks',
                        GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= dayLabels.length) {
                          return const SizedBox.shrink();
                        }
                        final isToday = idx == 6;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            dayLabels[idx],
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: isToday
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isToday
                                  ? primary
                                  : Colors.grey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        if (value == meta.max) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          value.round().toString(),
                          style: GoogleFonts.inter(
                              fontSize: 10, color: Colors.grey),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: isDark
                        ? Colors.white10
                        : Colors.grey.withValues(alpha: 0.15),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  final isToday = i == 6;
                  final val = completedPerDay[i];
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: val,
                        width: 22,
                        borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(
                          colors: isToday
                              ? [primary, primary.withValues(alpha: 0.6)]
                              : [
                                  primary.withValues(alpha: 0.5),
                                  primary.withValues(alpha: 0.25)
                                ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
