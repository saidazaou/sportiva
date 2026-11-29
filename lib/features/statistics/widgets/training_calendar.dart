import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';

/// Calendario mensile: i giorni con almeno un allenamento sono evidenziati.
class TrainingCalendar extends StatefulWidget {
  const TrainingCalendar({super.key, required this.trainingDays});
  final Set<DateTime> trainingDays;

  @override
  State<TrainingCalendar> createState() => _TrainingCalendarState();
}

class _TrainingCalendarState extends State<TrainingCalendar> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final first = _month;
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    final offset = first.weekday - 1; // lunedì = 0
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    const labels = ['L', 'M', 'M', 'G', 'V', 'S', 'D'];
    final trained = List.generate(
      daysInMonth,
      (i) => DateTime(first.year, first.month, i + 1),
    ).where(widget.trainingDays.contains).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Mese precedente',
                onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(Fmt.monthYear(_month), style: t.titleMedium),
                    Text('$trained giorni di allenamento', style: t.bodySmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Mese successivo',
                onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final l in labels)
                Expanded(
                  child: Center(child: Text(l, style: t.bodySmall)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              mainAxisExtent: 40,
            ),
            itemCount: offset + daysInMonth,
            itemBuilder: (context, i) {
              if (i < offset) return const SizedBox.shrink();
              final day = DateTime(first.year, first.month, i - offset + 1);
              final active = widget.trainingDays.contains(day);
              final isToday = day == today;
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? AppColors.lime : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: isToday && !active ? Border.all(color: AppColors.lime) : null,
                ),
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    color: active ? AppColors.onLime : AppColors.textSecondary,
                    fontWeight: active || isToday ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
