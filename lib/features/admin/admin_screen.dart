import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';

/// Pannello amministratore (accessibile solo al ruolo admin).
/// Permette di gestire i contenuti senza modificare il codice.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pannello amministratore'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Esercizi', icon: Icon(Icons.fitness_center)),
              Tab(text: 'Programmi', icon: Icon(Icons.view_list_rounded)),
              Tab(text: 'Categorie', icon: Icon(Icons.category_outlined)),
              Tab(text: 'Sport', icon: Icon(Icons.sports)),
            ],
          ),
        ),
        body: Column(
          children: [
            if (ref.watch(supabaseProvider).isEnabled) const _PublishBar(),
            const Expanded(
              child: TabBarView(children: [_ExercisesTab(), _ProgramsTab(), _CategoriesTab(), _SportsTab()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Con Supabase attivo: pubblica sul server tutti i contenuti presenti sul dispositivo.
class _PublishBar extends ConsumerStatefulWidget {
  const _PublishBar();
  @override
  ConsumerState<_PublishBar> createState() => _PublishBarState();
}

class _PublishBarState extends ConsumerState<_PublishBar> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surface,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        const Icon(Icons.cloud_upload_outlined, color: AppColors.lime),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Le modifiche vengono salvate anche sul server. Puoi pubblicare tutti i contenuti del dispositivo.',
          ),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _busy = true);
                  try {
                    final n = await ref.read(contentRepositoryProvider).pushAllToRemote();
                    if (context.mounted) _snack(context, '$n contenuti pubblicati sul server.');
                  } catch (e) {
                    if (context.mounted) _snack(context, 'Pubblicazione non riuscita: $e');
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
          child: Text(_busy ? 'Pubblicazione…' : 'Pubblica tutto'),
        ),
      ],
    ),
  );
}

Widget _tabBody(List<Widget> children, {Widget? action}) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 1000),
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (action != null) ...[Align(alignment: Alignment.centerRight, child: action), const SizedBox(height: 12)],
        ...children,
      ],
    ),
  ),
);

Future<bool> _confirmDelete(BuildContext context, String what) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eliminare $what?'),
        content: const Text('L\'operazione non può essere annullata.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annulla')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Elimina'),
          ),
        ],
      ),
    ) ??
    false;

void _snack(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

// ------------------------------------------------------------- ESERCIZI
class _ExercisesTab extends ConsumerStatefulWidget {
  const _ExercisesTab();
  @override
  ConsumerState<_ExercisesTab> createState() => _ExercisesTabState();
}

class _ExercisesTabState extends ConsumerState<_ExercisesTab> {
  String? _sport = 'football';

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(allSportsProvider).value ?? const <Sport>[];
    final exercises =
        ref.watch(exercisesProvider((sportId: _sport, categoryId: null, onlyActive: false))).value ?? const [];
    return _tabBody(
      action: FilledButton.icon(
        onPressed: () => context.push('/admin/exercise/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nuovo esercizio'),
      ),
      [
        DropdownButtonFormField<String?>(
          isExpanded: true,
          initialValue: _sport,
          decoration: const InputDecoration(labelText: 'Sport'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Tutti gli sport')),
            for (final s in sports) DropdownMenuItem(value: s.id, child: Text(s.name)),
          ],
          onChanged: (v) => setState(() => _sport = v),
        ),
        const SizedBox(height: 12),
        Text('${exercises.length} esercizi', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        for (final e in exercises)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(e.name),
              subtitle: Text(
                '${e.level.label} · ${e.sets}×${e.reps} · rec. ${e.restSeconds}s${e.isActive ? '' : ' · NASCOSTO'}',
              ),
              onTap: () => context.push('/admin/exercise/${e.id}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Modifica',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => context.push('/admin/exercise/${e.id}'),
                  ),
                  IconButton(
                    tooltip: 'Elimina',
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () async {
                      if (!await _confirmDelete(context, '"${e.name}"')) return;
                      await ref.read(contentRepositoryProvider).deleteExercise(e.id);
                      if (context.mounted) _snack(context, 'Esercizio eliminato');
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------ PROGRAMMI
class _ProgramsTab extends ConsumerWidget {
  const _ProgramsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programs = ref.watch(programsProvider).value ?? const <TrainingProgram>[];
    return _tabBody(
      action: FilledButton.icon(
        onPressed: () => context.push('/admin/program/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nuovo programma'),
      ),
      [
        for (final p in programs)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(IconRegistry.of(p.iconKey), color: AppColors.lime),
              title: Text(p.name),
              subtitle: Text('${p.level.label} · ${p.estimatedMinutes} min${p.isFeatured ? ' · In evidenza' : ''}'),
              onTap: () => context.push('/admin/program/${p.id}'),
              trailing: IconButton(
                tooltip: 'Elimina',
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                onPressed: () async {
                  if (!await _confirmDelete(context, '"${p.name}"')) return;
                  await ref.read(contentRepositoryProvider).deleteProgram(p.id);
                },
              ),
            ),
          ),
      ],
    );
  }
}

// ----------------------------------------------------------- CATEGORIE
class _CategoriesTab extends ConsumerStatefulWidget {
  const _CategoriesTab();
  @override
  ConsumerState<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends ConsumerState<_CategoriesTab> {
  String _sport = 'football';

  Future<void> _edit(ExerciseCategory? c) async {
    final name = TextEditingController(text: c?.name);
    final desc = TextEditingController(text: c?.description);
    var icon = c?.iconKey ?? 'star';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(c == null ? 'Nuova categoria' : 'Modifica categoria'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nome'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: desc,
                  decoration: const InputDecoration(labelText: 'Descrizione'),
                ),
                const SizedBox(height: 12),
                _IconPicker(value: icon, onChanged: (v) => setState(() => icon = v)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annulla')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salva')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final repo = ref.read(contentRepositoryProvider);
    final existing = ref.read(categoriesProvider(_sport)).value ?? const [];
    await repo.saveCategory(
      ExerciseCategory(
        id: c?.id ?? '${_sport}_${DateTime.now().millisecondsSinceEpoch}',
        sportId: _sport,
        name: name.text.trim(),
        description: desc.text.trim(),
        iconKey: icon,
        sortOrder: c?.sortOrder ?? existing.length + 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(allSportsProvider).value ?? const <Sport>[];
    final cats = ref.watch(categoriesProvider(_sport)).value ?? const <ExerciseCategory>[];
    return _tabBody(
      action: FilledButton.icon(
        onPressed: () => _edit(null),
        icon: const Icon(Icons.add),
        label: const Text('Nuova categoria'),
      ),
      [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: sports.any((s) => s.id == _sport) ? _sport : null,
          decoration: const InputDecoration(labelText: 'Sport'),
          items: [for (final s in sports) DropdownMenuItem(value: s.id, child: Text(s.name))],
          onChanged: (v) => setState(() => _sport = v ?? _sport),
        ),
        const SizedBox(height: 12),
        for (final c in cats)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(IconRegistry.of(c.iconKey), color: AppColors.lime),
              title: Text(c.name),
              subtitle: c.description.isEmpty ? null : Text(c.description),
              onTap: () => _edit(c),
              trailing: IconButton(
                tooltip: 'Elimina',
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                onPressed: () async {
                  if (!await _confirmDelete(context, 'la categoria "${c.name}"')) return;
                  final done = await ref.read(contentRepositoryProvider).deleteCategory(c.id);
                  if (!done && context.mounted) {
                    _snack(context, 'Sposta o elimina prima gli esercizi di questa categoria.');
                  }
                },
              ),
            ),
          ),
        if (cats.isEmpty) const EmptyState(icon: Icons.category_outlined, title: 'Nessuna categoria per questo sport'),
      ],
    );
  }
}

// --------------------------------------------------------------- SPORT
class _SportsTab extends ConsumerWidget {
  const _SportsTab();

  Future<void> _edit(BuildContext context, WidgetRef ref, Sport? s, int count) async {
    final name = TextEditingController(text: s?.name);
    final desc = TextEditingController(text: s?.description);
    final color = TextEditingController(text: s?.colorHex ?? '#C6F432');
    final image = TextEditingController(text: s?.imageUrl);
    var icon = s?.iconKey ?? 'soccer';
    var active = s?.isActive ?? true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(s == null ? 'Nuovo sport' : 'Modifica sport'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nome'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: desc,
                    decoration: const InputDecoration(labelText: 'Descrizione'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: color,
                    decoration: const InputDecoration(labelText: 'Colore (es. #C6F432)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: image,
                    decoration: const InputDecoration(labelText: 'URL immagine (facoltativo)'),
                  ),
                  const SizedBox(height: 12),
                  _IconPicker(value: icon, onChanged: (v) => setState(() => icon = v)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Visibile agli utenti'),
                    value: active,
                    onChanged: (v) => setState(() => active = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annulla')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salva')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await ref
        .read(contentRepositoryProvider)
        .saveSport(
          Sport(
            id: s?.id ?? 'sport_${DateTime.now().millisecondsSinceEpoch}',
            name: name.text.trim(),
            description: desc.text.trim(),
            colorHex: color.text.trim(),
            iconKey: icon,
            imageUrl: image.text.trim().isEmpty ? null : image.text.trim(),
            isActive: active,
            sortOrder: s?.sortOrder ?? count + 1,
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sports = ref.watch(allSportsProvider).value ?? const <Sport>[];
    return _tabBody(
      action: FilledButton.icon(
        onPressed: () => _edit(context, ref, null, sports.length),
        icon: const Icon(Icons.add),
        label: const Text('Nuovo sport'),
      ),
      [
        for (final s in sports)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(IconRegistry.of(s.iconKey), color: AppColors.fromHex(s.colorHex)),
              title: Text(s.name),
              subtitle: Text(s.isActive ? 'Visibile' : 'Nascosto'),
              onTap: () => _edit(context, ref, s, sports.length),
              trailing: IconButton(
                tooltip: 'Elimina',
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                onPressed: () async {
                  if (!await _confirmDelete(context, 'lo sport "${s.name}"')) return;
                  final done = await ref.read(contentRepositoryProvider).deleteSport(s.id);
                  if (!done && context.mounted) _snack(context, 'Elimina prima le categorie di questo sport.');
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _IconPicker extends StatelessWidget {
  const _IconPicker({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    isExpanded: true,
    initialValue: IconRegistry.icons.containsKey(value) ? value : null,
    decoration: const InputDecoration(labelText: 'Icona'),
    items: [
      for (final e in IconRegistry.icons.entries)
        DropdownMenuItem(
          value: e.key,
          child: Row(children: [Icon(e.value, size: 20), const SizedBox(width: 10), Text(e.key)]),
        ),
    ],
    onChanged: (v) => onChanged(v ?? value),
  );
}
