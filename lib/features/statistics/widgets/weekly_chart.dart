import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../stats_calculator.dart';

/// Grafico a barre dei minuti di allenamento negli ultimi 7 giorni.
class WeeklyChart extends StatelessWidget {
  const WeeklyChart({super.key, required this.days, this.height = 180});

  final List<DayStat> days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxMin = days.fold<int>(0, (a, d) => d.minutes > a ? d.minutes : a);
    final top = (maxMin < 10 ? 10 : (maxMin * 1.25)).toDouble();
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: top,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: top / 4,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.outline, strokeWidth: 0.6, dashArray: [4, 4]),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= days.length) return const SizedBox.shrink();
                  final isToday = i == days.length - 1;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      isToday ? 'Oggi' : Fmt.weekdayShort(days[i].day),
                      style: TextStyle(
                        fontSize: 11,
                        color: isToday ? AppColors.lime : AppColors.textMuted,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.surfaceHighest,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${rod.toY.toInt()} min',
                const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < days.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: days[i].minutes.toDouble(),
                    width: 18,
                    color: days[i].minutes > 0 ? AppColors.lime : AppColors.surfaceHighest,
                    borderRadius: BorderRadius.circular(6),
                    backDrawRodData: BackgroundBarChartRodData(show: true, toY: top, color: AppColors.surfaceHigh),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
