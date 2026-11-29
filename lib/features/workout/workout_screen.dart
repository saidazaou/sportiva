import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../automatic_counter/camera_consent_dialog.dart';
import '../automatic_counter/camera_counter_view.dart';
import '../automatic_counter/camera_support.dart';
import '../video_player/sportiva_video_player.dart';
import 'domain/workout_engine.dart';
import 'widgets/completion_view.dart';
import 'widgets/phase_panel.dart';
import 'widgets/workout_controls.dart';
import 'workout_controller.dart';

/// Schermata di allenamento guidato, per un singolo esercizio o un programma.
class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen.exercise({super.key, required String this.exerciseId}) : programId = null, startIndex = 0;
  const WorkoutScreen.program({super.key, required String this.programId, this.startIndex = 0}) : exerciseId = null;

  final String? exerciseId;
  final String? programId;
  final int startIndex;

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  WorkoutController? _controller;
  String? _error;
  final Map<String, String?> _videoUrls = {};
  final Map<String, bool> _videoSample = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final content = ref.read(contentRepositoryProvider);
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    List<WorkoutItem> items;
    String title;
    if (widget.programId != null) {
      final program = await content.getProgram(widget.programId!);
      final list = await content.programItems(widget.programId!);
      items = [
        for (final i in list)
          WorkoutItem(
            exercise: i.exercise,
            sets: i.sets,
            reps: i.reps,
            workSeconds: i.durationSeconds,
            restSeconds: i.restSeconds,
          ),
      ];
      title = program?.name ?? 'Programma';
    } else {
      final ex = await content.getExercise(widget.exerciseId!);
      items = ex == null ? [] : [WorkoutItem.fromExercise(ex)];
      title = ex?.name ?? 'Esercizio';
    }
    if (items.isEmpty) {
      setState(() => _error = 'Nessun esercizio disponibile.');
      return;
    }
    for (final it in items) {
      final videos = await content.videosFor(it.exercise.id);
      _videoUrls[it.exercise.id] = videos.isEmpty ? null : videos.first.url;
      _videoSample[it.exercise.id] = videos.isNotEmpty && videos.first.isSample;
    }
    final c = WorkoutController(
      items: items,
      repository: ref.read(workoutRepositoryProvider),
      userId: user.id,
      title: title,
      programId: widget.programId,
      startIndex: widget.startIndex,
    );
    // Per gli esercizi a tempo la modalità predefinita è il timer.
    if (c.engine.current.exercise.isTimed) c.engine.setCountMode(CountMode.timer);
    c.start();
    if (!mounted) return;
    setState(() => _controller = c);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _confirmExit() async {
    final c = _controller;
    if (c == null || c.engine.isCompleted) {
      _leave();
      return;
    }
    final wasPaused = c.engine.isPaused;
    c.pause();
    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terminare l\'allenamento?'),
        content: const Text('Le serie già completate verranno salvate.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Continua')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Termina')),
        ],
      ),
    );
    if (end == true) {
      c.finish();
    } else if (!wasPaused) {
      c.togglePause();
    }
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Future<void> _selectMode(CountMode mode) async {
    final c = _controller!;
    if (mode == CountMode.camera) {
      final profileRepo = ref.read(userRepositoryProvider);
      final profile = ref.read(profileProvider).value;
      if (profile == null || !profile.cameraConsent || (profile.isMinor && !profile.parentalConsent)) {
        final wasPaused = c.engine.isPaused;
        c.pause();
        final ok = await showCameraConsentDialog(context, profile);
        if (!wasPaused) c.togglePause();
        if (!ok) return;
        if (profile != null) {
          await profileRepo.saveProfile(
            profile.copyWith(cameraConsent: true, parentalConsent: profile.isMinor ? true : profile.parentalConsent),
          );
        }
      }
    }
    c.setCountMode(mode);
  }

  void _showVideo(Exercise ex) {
    final url = _videoUrls[ex.id];
    final c = _controller!;
    final wasPaused = c.engine.isPaused;
    c.pause();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ex.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (url != null)
              SportivaVideoPlayer(url: url, isSample: _videoSample[ex.id] ?? false, autoplay: true)
            else
              const EmptyState(icon: Icons.videocam_off_outlined, title: 'Nessun video per questo esercizio'),
            const SizedBox(height: 12),
            for (final tip in ex.technicalTips.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle, size: 18, color: AppColors.lime),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tip)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ).whenComplete(() {
      if (!wasPaused && !c.engine.isCompleted) c.togglePause();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyState(icon: Icons.info_outline, title: _error!),
        ),
      );
    }
    if (c == null) return const Scaffold(body: LoadingView());

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.space): c.togglePause,
          const SingleActivator(LogicalKeyboardKey.mediaPlayPause): c.togglePause,
          const SingleActivator(LogicalKeyboardKey.equal): c.addRep,
          const SingleActivator(LogicalKeyboardKey.add): c.addRep,
          const SingleActivator(LogicalKeyboardKey.numpadAdd): c.addRep,
        },
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            final e = c.engine;
            if (e.isCompleted) {
              return Scaffold(
                body: SafeArea(
                  child: CompletionView(
                    controller: c,
                    onHome: () => context.go('/'),
                    onRepeat: () => context.pushReplacement(
                      widget.programId != null
                          ? '/workout/program/${widget.programId}'
                          : '/workout/exercise/${widget.exerciseId}',
                    ),
                  ),
                ),
              );
            }
            return Scaffold(
              backgroundColor: AppColors.black,
              appBar: AppBar(
                backgroundColor: AppColors.black,
                leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Chiudi', onPressed: _confirmExit),
                title: Text(c.title, overflow: TextOverflow.ellipsis),
                actions: [
                  if (e.isProgram)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: InfoChip(
                        label: 'Esercizio ${e.itemIndex + 1} di ${e.items.length}',
                        color: AppColors.lime,
                      ),
                    ),
                ],
              ),
              body: SafeArea(child: _body(context, c)),
            );
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, WorkoutController c) {
    final e = c.engine;
    final ex = e.current.exercise;
    final cameraOn = e.countMode == CountMode.camera && e.phase != WorkoutPhase.completed;
    final camera = cameraOn
        ? CameraCounterView(
            key: ValueKey('cam_${e.itemIndex}_${ex.autoCountKind.name}'),
            kind: ex.autoCountKind,
            active: e.phase == WorkoutPhase.work && !e.isPaused,
            onRep: c.addRep,
            onStatus: (s) => WidgetsBinding.instance.addPostFrameCallback((_) => c.setCameraStatus(s)),
          )
        : null;

    final modeSelector = ModeSelector(
      compact: MediaQuery.sizeOf(context).width < 480,
      exercise: ex,
      mode: e.countMode,
      cameraSupported: isCameraCountingSupported,
      onChanged: _selectMode,
    );
    final controls = WorkoutControls(controller: c);

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final panel = PhasePanel(controller: c, compact: !wide && box.maxHeight < 700);
        if (wide) {
          final url = _videoUrls[ex.id];
          return Padding(
            padding: const EdgeInsets.fromLTRB(32, 8, 32, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: box.maxWidth * 0.38,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (url != null)
                          SportivaVideoPlayer(
                            key: ValueKey(url + ex.id),
                            url: url,
                            isSample: _videoSample[ex.id] ?? false,
                            autoplay: true,
                          ),
                        const SizedBox(height: 16),
                        modeSelector,
                        const SizedBox(height: 16),
                        controls,
                        if (camera != null) ...[const SizedBox(height: 16), camera],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(child: panel),
              ],
            ),
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(child: modeSelector),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Rivedi il video',
                    onPressed: () => _showVideo(ex),
                    icon: const Icon(Icons.ondemand_video_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: panel),
                  if (camera != null) Positioned(top: 8, right: 12, width: 110, child: camera),
                ],
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: controls),
          ],
        );
      },
    );
  }
}
