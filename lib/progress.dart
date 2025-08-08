import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  _ProgressPageState createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage>
    with SingleTickerProviderStateMixin {
  double progress = 0;
  int secondsElapsed = 0;
  Timer? _timer;

  List<FlSpot> humidityData = [];
  List<FlSpot> moistureData = [];

  late AnimationController _progressAnimationController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();

    // Animation controller for progress bar
    _progressAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _progressAnimation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(
        parent: _progressAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _loadProgressData();
    _loadChartData();

    // Start time counter
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        secondsElapsed++;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _progressAnimationController.dispose();
    super.dispose();
  }

  void _loadProgressData() {
    FirebaseDatabase.instance.ref("progress").onValue.listen((event) {
      final data = event.snapshot.value;
      if (data != null && data is Map) {
        double newProgress =
            double.tryParse(data["percentage"].toString()) ?? 0;

        // Animate progress bar only if value changed
        if (newProgress != progress) {
          _progressAnimationController.reset();
          _progressAnimation =
              Tween<double>(
                begin: progress / 100,
                end: newProgress / 100,
              ).animate(
                CurvedAnimation(
                  parent: _progressAnimationController,
                  curve: Curves.easeInOut,
                ),
              );
          _progressAnimationController.forward();

          setState(() {
            progress = newProgress;
          });
        }
      }
    });
  }

  void _loadChartData() async {
    final snapshot = await FirebaseDatabase.instance.ref("progress_log").get();

    if (snapshot.exists) {
      final data = snapshot.value as Map;

      List<FlSpot> humidity = [];
      List<FlSpot> moisture = [];

      int index = 0;
      for (var entry in data.entries) {
        final entryData = entry.value as Map;

        double h = double.tryParse(entryData['humidity'].toString()) ?? 0;
        double m = double.tryParse(entryData['moisture'].toString()) ?? 0;

        humidity.add(FlSpot(index.toDouble(), h));
        moisture.add(FlSpot(index.toDouble(), m));
        index++;
      }

      setState(() {
        humidityData = humidity;
        moistureData = moisture;
      });
    }
  }

  String _formatDuration(int totalSeconds) {
    final duration = Duration(seconds: totalSeconds);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  Widget _buildChart() {
    if (humidityData.isEmpty || moistureData.isEmpty) {
      return const Center(child: Text("No chart data available"));
    }

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: humidityData.length > 0 ? humidityData.length.toDouble() - 1 : 0,
        minY: 0,
        maxY: 100,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 20,
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: Colors.grey.shade300, strokeWidth: 1),
          getDrawingVerticalLine: (value) =>
              FlLine(color: Colors.grey.shade300, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 20,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Text(
                    '${value.toInt()}%',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: 1,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                );
              },
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey.shade400),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: humidityData,
            isCurved: true,
            color: Colors.orange.shade700,
            barWidth: 3,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.orange.shade200.withOpacity(0.3),
            ),
          ),
          LineChartBarData(
            spots: moistureData,
            isCurved: true,
            color: Colors.green.shade700,
            barWidth: 3,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.green.shade200.withOpacity(0.3),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (touchedSpot) => Colors.blueGrey.withOpacity(0.8),
            // getTooltipColor:  Colors.blueGrey.withOpacity(0.8),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((e) {
                String label = e.barIndex == 0 ? 'Humidity' : 'Moisture';
                return LineTooltipItem(
                  '$label\n${e.y.toStringAsFixed(1)}%',
                  const TextStyle(color: Colors.white),
                );
              }).toList();
            },
          ),
        ),
        // Animate chart on first build
        // fl_chart automatically animates on rebuild if we provide changing data
      ),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dehydration Progress"),
        backgroundColor: Colors.blue.shade700,
        elevation: 6,
        shadowColor: Colors.blue.shade200,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress percentage display
            Text(
              "Progress",
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            AnimatedBuilder(
              animation: _progressAnimationController,
              builder: (context, child) {
                return Text(
                  "${(_progressAnimation.value * 100).toStringAsFixed(1)}%",
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.blue.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                );
              },
            ),
            const SizedBox(height: 12),

            // Animated progress bar with gradient
            AnimatedBuilder(
              animation: _progressAnimationController,
              builder: (context, child) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: LinearProgressIndicator(
                    value: _progressAnimation.value,
                    minHeight: 20,
                    backgroundColor: Colors.grey.shade300,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.blue.shade700,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Elapsed time card with shadow and rounded corners
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.shade200.withOpacity(0.5),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.timer, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    "Elapsed Time: ${_formatDuration(secondsElapsed)}",
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.blue.shade900,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Chart title
            Text(
              "Humidity & Moisture Over Time",
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Chart container with shadow and rounded corners
            Container(
              height: 320,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
                borderRadius: BorderRadius.circular(24),
              ),
              child: _buildChart(),
            ),

            const SizedBox(height: 20),

            // Legend with colors and labels
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                LegendDot(color: Colors.orange, label: "Humidity"),
                SizedBox(width: 24),
                LegendDot(color: Colors.green, label: "Moisture"),
              ],
            ),
          ],
        ),
      ),
      backgroundColor: Colors.grey.shade100,
    );
  }
}

class LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const LegendDot({required this.color, required this.label, Key? key})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5),
                blurRadius: 6,
                spreadRadius: 1,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
