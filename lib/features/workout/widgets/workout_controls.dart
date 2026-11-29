import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../workout_controller.dart';

/// Barra comandi: pausa/riprendi, ripeti, salta, termina.
class WorkoutControls extends StatelessWidget {
  const WorkoutControls({super.key, required this.controller});
  final WorkoutController controller;

  @override
  Widget build(BuildContext context) {
    final e = controller.engine;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        FilledButton.tonalIcon(
          onPressed: controller.togglePause,
          icon: Icon(e.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded),
          label: Text(e.isPaused ? 'Riprendi' : 'Pausa'),
        ),
        OutlinedButton.icon(
          onPressed: controller.repeatExercise,
          icon: const Icon(Icons.replay_rounded),
          label: const Text('Ripeti'),
        ),
        if (e.isProgram)
          OutlinedButton.icon(
            onPressed: controller.skipExercise,
            icon: const Icon(Icons.skip_next_rounded),
            label: const Text('Salta'),
          ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: controller.finish,
          icon: const Icon(Icons.stop_rounded),
          label: const Text('Termina'),
        ),
      ],
    );
  }
}

/// Selettore della modalità di conteggio (manuale / timer / fotocamera).
class ModeSelector extends StatelessWidget {
  const ModeSelector({
    super.key,
    required this.exercise,
    required this.mode,
    required this.cameraSupported,
    required this.onChanged,
    this.compact = false,
  });

  /// Su schermi stretti mostra solo il testo, senza icone.
  final bool compact;
  final Exercise exercise;
  final CountMode mode;
  final bool cameraSupported;
  final ValueChanged<CountMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final timedOnly = exercise.countingUnit == CountingUnit.seconds;
    final cameraOk = cameraSupported && exercise.supportsCamera;
    final cameraReason = !exercise.supportsCamera
        ? 'Questo esercizio non è riconoscibile con la fotocamera: usa il conteggio manuale.'
        : 'Il riconoscimento con fotocamera è disponibile solo sull\'app Android.';
    return Tooltip(
      message: cameraOk ? 'Scegli come contare' : cameraReason,
      child: SegmentedButton<CountMode>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.lime,
          selectedForegroundColor: AppColors.onLime,
        ),
        segments: [
          ButtonSegment(
            value: CountMode.manual,
            icon: compact ? null : const Icon(Icons.touch_app_outlined),
            label: const Text('Manuale'),
            enabled: !timedOnly,
          ),
          ButtonSegment(
            value: CountMode.timer,
            icon: compact ? null : const Icon(Icons.timer_outlined),
            label: const Text('Timer'),
          ),
          ButtonSegment(
            value: CountMode.camera,
            icon: compact ? null : const Icon(Icons.videocam_outlined),
            label: const Text('Camera'),
            enabled: cameraOk && !timedOnly,
          ),
        ],
        selected: {mode},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}
