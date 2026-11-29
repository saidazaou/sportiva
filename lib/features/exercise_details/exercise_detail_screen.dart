import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../data/models/models.dart';
import '../automatic_counter/camera_support.dart';
import '../video_player/sportiva_video_player.dart';

/// Scheda dettagliata dell'esercizio con video e pulsante "INIZIA ESERCIZIO".
class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});
  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = ref.watch(exerciseProvider(exerciseId));
    return exercise.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(body: ErrorView(e)),
      data: (ex) => ex == null
          ? Scaffold(
              appBar: AppBar(),
              body: const Padding(
                padding: EdgeInsets.all(24),
                child: EmptyState(icon: Icons.search_off, title: 'Esercizio non trovato'),
              ),
            )
          : _Detail(ex: ex),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.ex});
  final Exercise ex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final sport = ref.watch(sportProvider(ex.sportId)).value;
    final category = ref.watch(categoryProvider(ex.categoryId)).value;
    final videos = ref.watch(exerciseVideosProvider(ex.id)).value ?? const <ExerciseVideo>[];
    final user = ref.watch(currentUserProvider);
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final isTv = ref.watch(isTvProvider);

    final media = videos.isNotEmpty
        ? SportivaVideoPlayer(url: videos.first.url, isSample: videos.first.isSample)
        : AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: CoverArt(imageUrl: ex.coverImageUrl, iconKey: category?.iconKey, iconSize: 90),
            ),
          );

    final startButton = FilledButton.icon(
      autofocus: isTv,
      onPressed: () => context.push('/workout/exercise/${ex.id}'),
      icon: const Icon(Icons.play_arrow_rounded, size: 28),
      label: const Text('INIZIA ESERCIZIO'),
    );

    final perSet = ex.countingUnit == CountingUnit.seconds ? '${ex.durationSeconds} s' : '${ex.reps}';
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (sport != null) InfoChip(label: sport.name, icon: Icons.sports, color: AppColors.lime),
            if (category != null) InfoChip(label: category.name, icon: Icons.category_outlined),
            LevelBadge(ex.level),
            InfoChip(label: ex.ageLabel, icon: Icons.cake_outlined),
          ],
        ),
        const SizedBox(height: 12),
        Text(ex.name, style: t.headlineMedium),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _Param(label: 'Serie', value: '${ex.sets}'),
            ),
            Expanded(
              child: _Param(
                label: ex.countingUnit == CountingUnit.seconds ? 'Durata' : ex.countingUnit.label,
                value: perSet,
              ),
            ),
            Expanded(
              child: _Param(label: 'Recupero', value: '${ex.restSeconds} s'),
            ),
            Expanded(
              child: _Param(label: 'Totale', value: Fmt.minutesLabel(ex.estimatedTotalSeconds)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _CountingInfo(ex: ex),
        if (user != null) _ProgressInfo(userId: user.id, exerciseId: ex.id, unit: ex.countingUnit),
      ],
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Section(
          'Descrizione',
          icon: Icons.notes_rounded,
          child: Text(ex.description, style: t.bodyLarge?.copyWith(color: AppColors.textSecondary)),
        ),
        _Section(
          'Obiettivo',
          icon: Icons.flag_outlined,
          child: Text(ex.objective, style: t.bodyLarge?.copyWith(color: AppColors.textSecondary)),
        ),
        _ListSection('Attrezzatura necessaria', Icons.sports_handball_outlined, ex.equipment, AppColors.textSecondary),
        _ListSection('Indicazioni tecniche', Icons.check_circle_outline, ex.technicalTips, AppColors.lime),
        _ListSection('Errori da evitare', Icons.cancel_outlined, ex.commonMistakes, AppColors.danger),
        _ListSection('Varianti più facili', Icons.south_rounded, ex.easierVariants, AppColors.beginner),
        _ListSection('Varianti più difficili', Icons.north_rounded, ex.harderVariants, AppColors.advanced),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(category?.name ?? ''),
        // Aperto da un link diretto: nessuna pagina precedente, torna alla home.
        leading: context.canPop()
            ? null
            : IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/')),
      ),
      bottomNavigationBar: wide
          ? null
          : SafeArea(
              child: Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: startButton),
            ),
      body: wide
          ? PageBody(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [media, const SizedBox(height: 20), startButton],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(flex: 6, child: Column(children: [header, const SizedBox(height: 12), details])),
                  ],
                ),
              ],
            )
          : PageBody(children: [media, const SizedBox(height: 20), header, const SizedBox(height: 8), details]),
    );
  }
}

class _Param extends StatelessWidget {
  const _Param({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
    child: Column(
      children: [
        FittedBox(
          child: Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.lime)),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall, maxLines: 1),
        ),
      ],
    ),
  );
}

class _CountingInfo extends StatelessWidget {
  const _CountingInfo({required this.ex});
  final Exercise ex;

  @override
  Widget build(BuildContext context) {
    final String text;
    final IconData icon;
    final Color color;
    if (ex.countingUnit == CountingUnit.seconds) {
      text = 'Esercizio a tempo: il timer gestisce serie e recuperi automaticamente.';
      icon = Icons.timer_outlined;
      color = AppColors.info;
    } else if (ex.supportsCamera && isCameraCountingSupported) {
      text =
          'Conteggio automatico con fotocamera disponibile (${ex.autoCountKind.label}). Puoi sempre correggere a mano.';
      icon = Icons.videocam_outlined;
      color = AppColors.success;
    } else if (ex.supportsCamera) {
      text =
          'Compatibile con il conteggio tramite fotocamera nell\'app Android. Qui usa il conteggio manuale o il timer.';
      icon = Icons.videocam_off_outlined;
      color = AppColors.warning;
    } else {
      text =
          'Conteggio manuale: premi +1 a ogni ${ex.countingUnit.singular}. La fotocamera non riconosce questo gesto in modo affidabile, quindi non conta in automatico.';
      icon = Icons.touch_app_outlined;
      color = AppColors.textSecondary;
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color == AppColors.textSecondary ? AppColors.textSecondary : color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressInfo extends ConsumerWidget {
  const _ProgressInfo({required this.userId, required this.exerciseId, required this.unit});
  final String userId;
  final String exerciseId;
  final CountingUnit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(sessionsProvider); // aggiorna dopo ogni allenamento
    return FutureBuilder<ExerciseProgress?>(
      future: ref.read(workoutRepositoryProvider).progressFor(userId, exerciseId),
      builder: (context, snap) {
        final p = snap.data;
        if (p == null || p.timesCompleted == 0) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            'Svolto ${p.timesCompleted} ${p.timesCompleted == 1 ? 'volta' : 'volte'}'
            '${unit != CountingUnit.seconds ? ' · record serie: ${p.bestSetReps} ${unit.short}' : ''}'
            '${p.lastPerformedAt != null ? ' · ultima: ${Fmt.dateShort(p.lastPerformedAt!)}' : ''}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.icon, required this.child});
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.lime),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _ListSection extends StatelessWidget {
  const _ListSection(this.title, this.icon, this.items, this.color);
  final String title;
  final IconData icon;
  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return _Section(
      title,
      icon: icon,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final i in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      i,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
