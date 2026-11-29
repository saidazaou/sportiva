import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../workout_controller.dart';

/// Schermata finale con il riepilogo dell'allenamento.
class CompletionView extends StatelessWidget {
  const CompletionView({super.key, required this.controller, required this.onHome, required this.onRepeat});

  final WorkoutController controller;
  final VoidCallback onHome;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context) {
    final e = controller.engine;
    final t = Theme.of(context).textTheme;
    final nothingDone = e.totalSets == 0;
    final full = !e.finishedEarly;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (_, s, child) => Transform.scale(scale: s, child: child),
                child: Container(
                  width: 110,
                  height: 110,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.symmetric(horizontal: 120),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (full ? AppColors.lime : AppColors.surfaceHigh).withValues(alpha: full ? 1 : 1),
                  ),
                  child: Icon(
                    full ? Icons.emoji_events_rounded : Icons.flag_rounded,
                    size: 56,
                    color: full ? AppColors.onLime : AppColors.lime,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                full ? 'Allenamento completato!' : 'Allenamento terminato',
                style: t.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                nothingDone
                    ? 'Non hai completato nessuna serie: questo allenamento non è stato salvato.'
                    : full
                    ? 'Ottimo lavoro, ${controller.title} è nel tuo diario.'
                    : 'Le serie completate sono state salvate. Potrai riprendere da dove hai lasciato.',
                style: t.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.2,
                children: [
                  StatTile(icon: Icons.timer_outlined, value: Fmt.duration(e.totalElapsed), label: 'Tempo totale'),
                  StatTile(icon: Icons.layers_outlined, value: '${e.totalSets}', label: 'Serie completate'),
                  StatTile(icon: Icons.repeat_rounded, value: '${e.totalReps}', label: 'Ripetizioni contate'),
                  StatTile(
                    icon: Icons.sports_soccer,
                    value: '${e.exercisesCompleted}/${e.items.length}',
                    label: 'Esercizi',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < e.items.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Icon(
                          e.results[i].skipped
                              ? Icons.skip_next_rounded
                              : e.results[i].setsCompleted > 0
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked,
                          color: e.results[i].setsCompleted > 0 ? AppColors.lime : AppColors.textMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(e.items[i].exercise.name, style: t.titleSmall)),
                        Text(
                          e.results[i].skipped
                              ? 'Saltato'
                              : e.items[i].exercise.countingUnit == CountingUnit.seconds
                              ? '${e.results[i].setsCompleted}/${e.items[i].sets} serie'
                              : '${e.results[i].setsCompleted}/${e.items[i].sets} serie · ${e.results[i].totalReps} ${e.items[i].exercise.countingUnit.short}',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              if (!nothingDone)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      controller.isSaved ? Icons.cloud_done_outlined : Icons.hourglass_empty,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(controller.isSaved ? 'Salvato sul dispositivo' : 'Salvataggio…', style: t.bodySmall),
                  ],
                ),
              const SizedBox(height: 20),
              FilledButton.icon(
                autofocus: true,
                onPressed: onHome,
                icon: const Icon(Icons.home_rounded),
                label: const Text('TORNA ALLA HOME'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onRepeat,
                icon: const Icon(Icons.replay),
                label: const Text('Ripeti allenamento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
