import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/planner_provider.dart';

class PlannerReportsScreen extends StatelessWidget {
  const PlannerReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final planner = Provider.of<PlannerProvider>(context);
    final stats = planner.getTodayStats();
    final charts = planner.getWeeklyChartData();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('AI Coach Insights', style: TextStyle(fontWeight: FontWeight.bold)),
          bottom: const TabBar(
            indicatorColor: Colors.blueAccent,
            labelColor: Colors.blueAccent,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(icon: Icon(Icons.wb_sunny_outlined), text: "Daily Report"),
              Tab(icon: Icon(Icons.show_chart), text: "Weekly Analytics"),
              Tab(icon: Icon(Icons.auto_awesome), text: "AI Coach"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildDailyTab(context, stats, planner),
            _buildWeeklyTab(context, charts, planner),
            _buildAICoachTab(context, planner),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // DAILY REPORT TAB
  // ----------------------------------------------------
  Widget _buildDailyTab(BuildContext context, Map<String, dynamic> stats, PlannerProvider planner) {
    final pScore = stats['productivityScore'] as int;
    final hScore = stats['healthScore'] as int;
    final suggestions = stats['suggestions'] as List<String>;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Circular Scores Row
          Row(
            children: [
              Expanded(
                child: _buildProgressCard(
                  context,
                  'Productivity Score',
                  pScore / 100,
                  '$pScore%',
                  Colors.blueAccent,
                  'Based on completed vs scheduled tasks today.',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildProgressCard(
                  context,
                  'Health Score',
                  hScore / 100,
                  '$hScore%',
                  Colors.green,
                  'Calculated from hydration, meals, exercise, and breaks.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Detail Grid
          Text('Activity Breakdowns', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.4,
            children: [
              _buildMetricTile(context, 'Focus Time', '${stats['focusTime']} Mins', Icons.timer, Colors.blue),
              _buildMetricTile(context, 'Break Time', '${stats['breakTime']} Mins', Icons.coffee, Colors.orange),
              _buildMetricTile(context, 'Water Intake', '${stats['waterIntake']} ml', Icons.local_drink, Colors.teal),
              _buildMetricTile(context, 'Sleep Goal', stats['sleepGoal'].toString(), Icons.bed, Colors.purple),
            ],
          ),
          const SizedBox(height: 24),

          // Suggestions Panel
          _buildSuggestionsSection(context, suggestions, planner),
        ],
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, String title, double value, String percentage, Color color, String description) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 70,
                  height: 70,
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: 6,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.1),
                  ),
                ),
                Text(percentage, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: const TextStyle(color: Colors.grey, fontSize: 10),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile(BuildContext context, String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionsSection(BuildContext context, List<String> suggestions, PlannerProvider planner) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blueAccent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.blueAccent),
              SizedBox(width: 8),
              Text(
                'AI Daily Coaching Suggestions',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...suggestions.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                    Expanded(child: Text(s, style: const TextStyle(fontSize: 13, height: 1.4))),
                  ],
                ),
              )),
          const SizedBox(height: 12),
          // Action button to record water drinking manually
          ElevatedButton.icon(
            onPressed: () {
              planner.incrementWaterIntake();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Recorded 250ml Water Intake!')));
            },
            icon: const Icon(Icons.local_drink),
            label: const Text('Record 250ml Water Drink'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------
  // WEEKLY ANALYTICS TAB
  // ----------------------------------------------------
  Widget _buildWeeklyTab(BuildContext context, Map<String, List<double>> charts, PlannerProvider planner) {
    final completed = charts['completed'] ?? [0, 0, 0, 0, 0, 0, 0];
    final sleep = charts['sleep'] ?? [7.5, 7.5, 7.5, 7.5, 7.5, 7.5, 7.5];
    final water = charts['water'] ?? [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tasks Completed (Last 7 Days)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: _buildBarChart(completed, Colors.blueAccent),
          ),
          const SizedBox(height: 32),
          Text('Hydration Tracking (Litres)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: _buildLineChart(water, Colors.cyan),
          ),
          const SizedBox(height: 32),
          Text('Sleep Analytics (Hours)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: _buildLineChart(sleep, Colors.indigoAccent),
          ),
          const SizedBox(height: 32),
          Text('Weekly Goal Progress', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...planner.settings.goals.map((goal) => _buildGoalProgressTile(goal)),
          if (planner.settings.goals.isEmpty)
            const Text('No current focus goals. Select goals in settings.', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<double> data, Color color) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 10,
        barTouchData: BarTouchData(enabled: true),
        titlesData: const FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: _getWeekdayTitles)),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(data.length, (index) {
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: data[index],
                color: color,
                width: 16,
                borderRadius: BorderRadius.circular(4),
              )
            ],
          );
        }),
      ),
    );
  }

  Widget _buildLineChart(List<double> data, Color color) {
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: _getWeekdayTitles)),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(data.length, (index) => FlSpot(index.toDouble(), data[index])),
            isCurved: true,
            color: color,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalProgressTile(String goal) {
    // Generate dummy progress for each goal that aligns with their names
    double value = 0.5;
    if (goal.contains('Meditation') || goal.contains('Sleep')) {
      value = 0.75;
    } else if (goal.contains('Programming') || goal.contains('Coding')) {
      value = 0.6;
    } else if (goal.contains('Gym')) {
      value = 0.4;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(goal, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('${(value * 100).round()}%', style: const TextStyle(color: Colors.blueAccent, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: value,
            backgroundColor: Colors.grey.withValues(alpha: 0.1),
            color: Colors.blueAccent,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }

  static Widget _getWeekdayTitles(double value, TitleMeta meta) {
    const style = TextStyle(
      color: Colors.grey,
      fontWeight: FontWeight.bold,
      fontSize: 10,
    );
    String text;
    switch (value.toInt()) {
      case 0: text = 'Mon'; break;
      case 1: text = 'Tue'; break;
      case 2: text = 'Wed'; break;
      case 3: text = 'Thu'; break;
      case 4: text = 'Fri'; break;
      case 5: text = 'Sat'; break;
      case 6: text = 'Sun'; break;
      default: text = ''; break;
    }
    return SideTitleWidget(
      axisSide: meta.axisSide,
      space: 4,
      child: Text(text, style: style),
    );
  }

  // ── AI COACH TAB ──────────────────────────────────────────────────────
  Widget _buildAICoachTab(BuildContext context, PlannerProvider planner) {
    final insights = planner.aiInsights;
    final habitInsights = planner.getHabitInsights();
    final stats = planner.getTodayStats();
    final pScore = stats['productivityScore'] as int;
    final hScore = stats['healthScore'] as int;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Coach header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white, size: 26),
                    SizedBox(width: 10),
                    Text('Your AI Coach', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Personalised insights based on your schedule, habits and productivity patterns.',
                    style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _miniScoreChip('Productivity', '$pScore%', Colors.white),
                    const SizedBox(width: 12),
                    _miniScoreChip('Health', '$hScore%', Colors.white),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // AI Dynamic Insights
          if (insights.isNotEmpty) ...
            [
              Text('Today\'s Coaching Insights', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...insights.asMap().entries.map((entry) => _buildInsightCard(entry.key, entry.value)),
            ],

          // Habit learning insights
          if (habitInsights.isNotEmpty) ...
            [
              const SizedBox(height: 24),
              Text('Adaptive Learning', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...habitInsights.map((s) => _buildInsightCard(0, s)),
            ],

          // Water intake action
          const SizedBox(height: 24),
          Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    planner.incrementWaterIntake();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Recorded 250ml 💧')));
                  },
                  icon: const Icon(Icons.local_drink),
                  label: const Text('Log Water 250ml'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildInsightCard(int index, String insight) {
    const colors = [Color(0xFF6366F1), Color(0xFF10B981), Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF3B82F6), Color(0xFF06B6D4)];
    final color = colors[index % colors.length];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.lightbulb_outline, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(insight, style: const TextStyle(fontSize: 13, height: 1.4))),
        ],
      ),
    );
  }

  Widget _miniScoreChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
          Text(label, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 10)),
        ],
      ),
    );
  }
}
