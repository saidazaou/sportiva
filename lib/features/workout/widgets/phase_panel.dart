import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../automatic_counter/domain/rep_detectors.dart';
import '../domain/workout_engine.dart';
import '../workout_controller.dart';
import 'timer_ring.dart';

/// Pannello centrale: cambia in base alla fase (preparati / serie / recupero).
class PhasePanel extends StatelessWidget {
  const PhasePanel({super.key, required this.controller, this.compact = false});

  final WorkoutController controller;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final e = controller.engine;
    return LayoutBuilder(
      builder: (context, box) {
        // L'anello usa lo spazio rimasto dopo testi e pulsanti, così tutto resta visibile.
        final ring = (box.maxHeight - 290).clamp(140.0, 320.0).toDouble();
        final child = switch (e.phase) {
          WorkoutPhase.getReady => _GetReady(controller: controller, ring: ring),
          WorkoutPhase.work => _Work(controller: controller, ring: ring),
          WorkoutPhase.rest => _Rest(controller: controller, ring: ring),
          WorkoutPhase.completed => const SizedBox.shrink(),
        };
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey('${e.phase}_${e.itemIndex}_${e.setNumber}'),
            child: Center(
              child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
            ),
          ),
        );
      },
    );
  }
}

class _PhaseLabel extends StatelessWidget {
  const _PhaseLabel(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(30)),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(color: color, fontWeight: FontWeight.w800, letterSpacing: 1.6, fontSize: 13),
    ),
  );
}

class _GetReady extends StatelessWidget {
  const _GetReady({required this.controller, required this.ring});
  final WorkoutController controller;
  final double ring;

  @override
  Widget build(BuildContext context) {
    final e = controller.engine;
    final t = Theme.of(context).textTheme;
    final item = e.current;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PhaseLabel(e.itemIndex > 0 ? 'Prossimo esercizio' : 'Preparati', AppColors.info),
        const SizedBox(height: 12),
        Text(item.exercise.name, style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          _targetLabel(item),
          style: t.bodyLarge?.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        TimerRing(
          size: ring,
          color: AppColors.info,
          progress: e.phaseProgress,
          child: Text(
            '${e.remaining ?? 0}',
            style: TextStyle(fontSize: ring * 0.32, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          autofocus: true,
          onPressed: controller.skipGetReady,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('INIZIA ORA'),
        ),
      ],
    );
  }
}

class _Work extends StatelessWidget {
  const _Work({required this.controller, required this.ring});
  final WorkoutController controller;
  final double ring;

  @override
  Widget build(BuildContext context) {
    final e = controller.engine;
    final t = Theme.of(context).textTheme;
    final item = e.current;
    final ex = item.exercise;
    final timed = e.isTimedSet;
    final countsReps = ex.countingUnit != CountingUnit.seconds;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PhaseLabel(
          e.isPaused ? 'In pausa' : 'Serie ${e.setNumber} di ${item.sets}',
          e.isPaused ? AppColors.warning : AppColors.lime,
        ),
        const SizedBox(height: 10),
        Text(ex.name, style: t.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(
          countsReps ? '${ex.countingUnit.label}: ${item.reps}' : 'Durata: ${item.workSeconds} s',
          style: t.titleMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        TimerRing(
          size: ring,
          progress: e.phaseProgress,
          color: e.isPaused ? AppColors.warning : AppColors.lime,
          child: timed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Fmt.duration(e.remaining ?? 0),
                      style: TextStyle(
                        fontSize: ring * 0.22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (countsReps)
                      Text(
                        '${e.currentReps} ${ex.countingUnit.short}',
                        style: TextStyle(fontSize: ring * 0.08, color: AppColors.textSecondary),
                      ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${e.currentReps}',
                      style: TextStyle(
                        fontSize: ring * 0.34,
                        fontWeight: FontWeight.w900,
                        height: 1,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'su ${item.reps} ${ex.countingUnit.short}',
                      style: TextStyle(fontSize: ring * 0.075, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Fmt.duration(e.phaseElapsed),
                      style: TextStyle(fontSize: ring * 0.07, color: AppColors.textMuted),
                    ),
                  ],
                ),
        ),
        if (e.countMode == CountMode.camera) ...[const SizedBox(height: 12), _CameraStatus(controller.cameraStatus)],
        const SizedBox(height: 18),
        if (countsReps)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton.filledTonal(
                tooltip: 'Correggi: −1',
                iconSize: 28,
                onPressed: e.currentReps > 0 ? controller.removeRep : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 16),
              SizedBox(
                height: 76,
                child: FilledButton.icon(
                  autofocus: true,
                  onPressed: e.isPaused ? null : controller.addRep,
                  icon: const Icon(Icons.add_rounded, size: 30),
                  label: Text('+1 ${ex.countingUnit.singular.toUpperCase()}'),
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          autofocus: !countsReps,
          onPressed: controller.completeSet,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Serie completata'),
        ),
      ],
    );
  }
}

class _CameraStatus extends StatelessWidget {
  const _CameraStatus(this.status);
  final RecognitionStatus? status;

  @override
  Widget build(BuildContext context) {
    final s = status ?? RecognitionStatus.starting;
    final color = switch (s) {
      RecognitionStatus.tracking => AppColors.success,
      RecognitionStatus.starting || RecognitionStatus.adjustPosition || RecognitionStatus.noPerson => AppColors.warning,
      RecognitionStatus.unsupported || RecognitionStatus.error => AppColors.danger,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s == RecognitionStatus.tracking ? Icons.visibility : Icons.visibility_off, size: 18, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              s == RecognitionStatus.tracking ? s.label : '${s.label} · non sto contando',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _Rest extends StatelessWidget {
  const _Rest({required this.controller, required this.ring});
  final WorkoutController controller;
  final double ring;

  @override
  Widget build(BuildContext context) {
    final e = controller.engine;
    final t = Theme.of(context).textTheme;
    final item = e.current;
    final lastReps = e.currentResult.repsPerSet.isEmpty ? 0 : e.currentResult.repsPerSet.last;
    final countsReps = item.exercise.countingUnit != CountingUnit.seconds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PhaseLabel(e.isPaused ? 'In pausa' : 'Recupero', AppColors.info),
        const SizedBox(height: 10),
        Text('Prossima: serie ${e.setNumber + 1} di ${item.sets}', style: t.titleMedium),
        const SizedBox(height: 16),
        TimerRing(
          size: ring,
          color: AppColors.info,
          progress: 1 - e.phaseProgress,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${e.remaining ?? 0}',
                style: TextStyle(
                  fontSize: ring * 0.3,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'secondi',
                style: TextStyle(fontSize: ring * 0.07, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (countsReps)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Serie ${e.setNumber}: ', style: t.bodyMedium),
                IconButton(
                  onPressed: () => controller.adjustLastSet(-1),
                  icon: const Icon(Icons.remove),
                  tooltip: 'Correggi −1',
                ),
                Text('$lastReps ${item.exercise.countingUnit.short}', style: t.titleMedium),
                IconButton(
                  onPressed: () => controller.adjustLastSet(1),
                  icon: const Icon(Icons.add),
                  tooltip: 'Correggi +1',
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: controller.addRestTime,
              icon: const Icon(Icons.more_time),
              label: const Text('+15 s'),
            ),
            FilledButton.icon(
              autofocus: true,
              onPressed: controller.skipRest,
              icon: const Icon(Icons.skip_next_rounded),
              label: const Text('Salta recupero'),
            ),
          ],
        ),
      ],
    );
  }
}

String _targetLabel(WorkoutItem item) {
  final ex = item.exercise;
  final perSet = ex.countingUnit == CountingUnit.seconds
      ? '${item.workSeconds} s'
      : '${item.reps} ${ex.countingUnit.short}';
  return '${item.sets} serie × $perSet · recupero ${item.restSeconds} s';
}
