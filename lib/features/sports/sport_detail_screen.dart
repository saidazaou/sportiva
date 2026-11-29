import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover_art.dart';
import '../../core/widgets/focus_card.dart';
import '../../core/widgets/page_scaffold.dart';
import '../programs/widgets/program_card.dart';

/// Dettaglio sport: categorie di esercizi e programmi dedicati.
class SportDetailScreen extends ConsumerWidget {
  const SportDetailScreen({super.key, required this.sportId});
  final String sportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sport = ref.watch(sportProvider(sportId)).value;
    final categories = ref.watch(categoriesProvider(sportId));
    final counts = ref.watch(exerciseCountsProvider(sportId)).value ?? const {};
    final programs = (ref.watch(programsProvider).value ?? const []).where((p) => p.sportId == sportId).toList();
    final color = AppColors.fromHex(sport?.colorHex);
    final t = Theme.of(context).textTheme;
    final isTv = ref.watch(isTvProvider);

    return Scaffold(
      appBar: AppBar(title: Text(sport?.name ?? '')),
      body: categories.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (cats) => PageBody(
          children: [
            SizedBox(
              height: 170,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CoverArt(imageUrl: sport?.imageUrl, iconKey: sport?.iconKey, color: color, iconSize: 110, seed: 5),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(sport?.name ?? '', style: t.headlineMedium),
                          const SizedBox(height: 4),
                          Text(sport?.description ?? '', style: t.bodyMedium),
                          const SizedBox(height: 8),
                          InfoChip(
                            label: '${counts.values.fold<int>(0, (a, b) => a + b)} esercizi · ${cats.length} categorie',
                            color: color,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader('Categorie di esercizi'),
            if (cats.isEmpty)
              const EmptyState(
                icon: Icons.category_outlined,
                title: 'Contenuti in arrivo',
                message: 'Le categorie di questo sport saranno disponibili presto.',
              )
            else
              ResponsiveGrid(
                minTileWidth: 200,
                aspectRatio: 1.6,
                children: [
                  for (var i = 0; i < cats.length; i++)
                    FocusCard(
                      autofocus: isTv && i == 0,
                      onTap: () => context.go('/sports/$sportId/category/${cats[i].id}'),
                      padding: const EdgeInsets.all(16),
                      semanticLabel: cats[i].name,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(IconRegistry.of(cats[i].iconKey), color: color),
                          ),
                          const Spacer(),
                          Text(cats[i].name, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(
                            (counts[cats[i].id] ?? 0) == 0 ? 'In arrivo' : '${counts[cats[i].id]} esercizi',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            if (programs.isNotEmpty) ...[
              const SizedBox(height: 28),
              const SectionHeader('Programmi'),
              ResponsiveGrid(
                minTileWidth: 230,
                aspectRatio: 1.0,
                children: [
                  for (final p in programs) ProgramCard(program: p, onTap: () => context.push('/programs/${p.id}')),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
