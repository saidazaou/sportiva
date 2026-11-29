import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../data/models/models.dart';
import '../exercises/widgets/exercise_card.dart';
import 'widgets/sport_card.dart';

/// Elenco degli sport + ricerca degli esercizi.
class SportsScreen extends ConsumerStatefulWidget {
  const SportsScreen({super.key});

  @override
  ConsumerState<SportsScreen> createState() => _SportsScreenState();
}

class _SportsScreenState extends ConsumerState<SportsScreen> {
  final _search = TextEditingController();
  List<Exercise>? _results;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _onSearch(String q) async {
    final r = q.trim().isEmpty ? null : await ref.read(contentRepositoryProvider).search(q);
    if (mounted) setState(() => _results = r);
  }

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(sportsProvider);
    final isTv = ref.watch(isTvProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Sport')),
      body: sports.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(e),
        data: (list) => PageBody(
          children: [
            Text('Scegli il tuo sport', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text('Ogni sport ha le sue categorie di esercizi.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (!isTv) ...[
              TextField(
                controller: _search,
                onChanged: _onSearch,
                decoration: const InputDecoration(
                  hintText: 'Cerca un esercizio (es. "dribbling", "tiro")',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (_results != null) ...[
              SectionHeader('Risultati (${_results!.length})'),
              if (_results!.isEmpty)
                const EmptyState(icon: Icons.search_off, title: 'Nessun esercizio trovato')
              else
                for (final ex in _results!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ExerciseTile(exercise: ex, onTap: () => context.push('/exercise/${ex.id}')),
                  ),
            ] else
              ResponsiveGrid(
                minTileWidth: 240,
                aspectRatio: 1.35,
                children: [
                  for (var i = 0; i < list.length; i++)
                    SportCard(
                      autofocus: isTv && i == 0,
                      sport: list[i],
                      subtitle: list[i].description.isEmpty ? null : list[i].description,
                      onTap: () => context.go('/sports/${list[i].id}'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
