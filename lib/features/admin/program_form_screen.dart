import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';

/// Creazione / modifica di un programma con la sua sequenza ordinata di
/// esercizi; per ogni esercizio si possono cambiare serie, ripetizioni e recupero.
class ProgramFormScreen extends ConsumerStatefulWidget {
  const ProgramFormScreen({super.key, required this.programId});
  final String programId;

  @override
  ConsumerState<ProgramFormScreen> createState() => _ProgramFormScreenState();
}

class _Entry {
  _Entry(this.id, this.exercise, {this.sets, this.reps, this.rest});
  final String id;
  final Exercise exercise;
  int? sets;
  int? reps;
  int? rest;
}

class _ProgramFormScreenState extends ConsumerState<ProgramFormScreen> {
  bool _loading = true;
  TrainingProgram? _original;
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _minutes = TextEditingController(text: '15');
  String _sportId = 'football';
  ExerciseLevel _level = ExerciseLevel.beginner;
  String _icon = 'program';
  bool _featured = false;
  final List<_Entry> _entries = [];

  bool get _isNew => widget.programId == 'new';
  String get _id => _original?.id ?? 'prog_${DateTime.now().millisecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_isNew) {
      final repo = ref.read(contentRepositoryProvider);
      final p = await repo.getProgram(widget.programId);
      if (p != null) {
        _original = p;
        _name.text = p.name;
        _description.text = p.description;
        _minutes.text = '${p.estimatedMinutes}';
        _sportId = p.sportId;
        _level = p.level;
        _icon = p.iconKey;
        _featured = p.isFeatured;
        for (final i in await repo.programItems(p.id)) {
          _entries.add(
            _Entry(i.entry.id, i.exercise, sets: i.entry.sets, reps: i.entry.reps, rest: i.entry.restSeconds),
          );
        }
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _addExercise() async {
    final all = await ref.read(contentRepositoryProvider).watchExercises(sportId: _sportId).first;
    if (!mounted) return;
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: ListView(
          children: [
            for (final e in all)
              ListTile(
                title: Text(e.name),
                subtitle: Text('${e.level.label} · ${e.sets}×${e.reps}'),
                onTap: () => Navigator.pop(context, e),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() => _entries.add(_Entry('${_id}_${DateTime.now().microsecondsSinceEpoch}', picked)));
    }
  }

  Future<void> _editEntry(_Entry e) async {
    final sets = TextEditingController(text: '${e.sets ?? e.exercise.sets}');
    final reps = TextEditingController(text: '${e.reps ?? e.exercise.reps}');
    final rest = TextEditingController(text: '${e.rest ?? e.exercise.restSeconds}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(e.exercise.name),
        content: Row(
          children: [
            Expanded(
              child: TextField(
                controller: sets,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Serie'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: reps,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Ripetizioni'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: rest,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Recupero s'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      e.sets = int.tryParse(sets.text);
      e.reps = int.tryParse(reps.text);
      e.rest = int.tryParse(rest.text);
    });
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inserisci il nome del programma.')));
      return;
    }
    final id = _id;
    final program = TrainingProgram(
      id: id,
      sportId: _sportId,
      name: _name.text.trim(),
      description: _description.text.trim(),
      level: _level,
      estimatedMinutes: int.tryParse(_minutes.text) ?? 15,
      iconKey: _icon,
      coverImageUrl: _original?.coverImageUrl,
      isFeatured: _featured,
      sortOrder: _original?.sortOrder ?? 99,
    );
    await ref.read(contentRepositoryProvider).saveProgram(program, [
      for (var i = 0; i < _entries.length; i++)
        ProgramExercise(
          id: _entries[i].id,
          programId: id,
          exerciseId: _entries[i].exercise.id,
          position: i,
          sets: _entries[i].sets,
          reps: _entries[i].reps,
          restSeconds: _entries[i].rest,
        ),
    ]);
    ref.invalidate(programItemsProvider(id));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Programma salvato')));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingView());
    final sports = ref.watch(allSportsProvider).value ?? const <Sport>[];
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Nuovo programma' : 'Modifica programma'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(onPressed: _save, child: const Text('Salva')),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nome programma *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Descrizione'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: sports.any((s) => s.id == _sportId) ? _sportId : null,
                      decoration: const InputDecoration(labelText: 'Sport'),
                      items: [for (final s in sports) DropdownMenuItem(value: s.id, child: Text(s.name))],
                      onChanged: (v) => setState(() => _sportId = v ?? _sportId),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<ExerciseLevel>(
                      isExpanded: true,
                      initialValue: _level,
                      decoration: const InputDecoration(labelText: 'Livello'),
                      items: [for (final l in ExerciseLevel.values) DropdownMenuItem(value: l, child: Text(l.label))],
                      onChanged: (v) => setState(() => _level = v ?? _level),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _minutes,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Minuti'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: IconRegistry.icons.containsKey(_icon) ? _icon : null,
                decoration: const InputDecoration(labelText: 'Icona'),
                items: [
                  for (final e in IconRegistry.icons.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Row(children: [Icon(e.value, size: 20), const SizedBox(width: 10), Text(e.key)]),
                    ),
                ],
                onChanged: (v) => setState(() => _icon = v ?? _icon),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('In evidenza nella home'),
                value: _featured,
                onChanged: (v) => setState(() => _featured = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text('Esercizi (${_entries.length})', style: t.titleMedium)),
                  FilledButton.tonalIcon(
                    onPressed: _addExercise,
                    icon: const Icon(Icons.add),
                    label: const Text('Aggiungi'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Trascina per riordinare. Tocca per modificare serie, ripetizioni e recupero.', style: t.bodySmall),
              const SizedBox(height: 8),
              if (_entries.isEmpty)
                const EmptyState(icon: Icons.playlist_add, title: 'Aggiungi il primo esercizio')
              else
                ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: true,
                  onReorderItem: (oldI, newI) => setState(() {
                    _entries.insert(newI, _entries.removeAt(oldI));
                  }),
                  children: [
                    for (var i = 0; i < _entries.length; i++)
                      Card(
                        key: ValueKey(_entries[i].id),
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.surfaceHighest,
                            child: Text('${i + 1}', style: const TextStyle(color: AppColors.lime)),
                          ),
                          title: Text(_entries[i].exercise.name),
                          subtitle: Text(
                            '${_entries[i].sets ?? _entries[i].exercise.sets} serie × ${_entries[i].reps ?? _entries[i].exercise.reps}'
                            ' · rec. ${_entries[i].rest ?? _entries[i].exercise.restSeconds}s',
                          ),
                          onTap: () => _editEntry(_entries[i]),
                          trailing: Padding(
                            padding: const EdgeInsets.only(right: 24),
                            child: IconButton(
                              tooltip: 'Rimuovi',
                              icon: const Icon(Icons.remove_circle_outline, color: AppColors.danger),
                              onPressed: () => setState(() => _entries.removeAt(i)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
