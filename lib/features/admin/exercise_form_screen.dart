import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/cover_art.dart';
import '../../data/models/models.dart';
import 'media_upload.dart';

/// Creazione / modifica di un esercizio (id "new" = nuovo esercizio).
class ExerciseFormScreen extends ConsumerStatefulWidget {
  const ExerciseFormScreen({super.key, required this.exerciseId});
  final String exerciseId;

  @override
  ConsumerState<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends ConsumerState<ExerciseFormScreen> {
  final _form = GlobalKey<FormState>();
  bool _loading = true;
  bool _saving = false;
  Exercise? _original;
  ExerciseVideo? _video;

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _objective = TextEditingController();
  final _minAge = TextEditingController(text: '6');
  final _maxAge = TextEditingController(text: '99');
  final _duration = TextEditingController(text: '45');
  final _sets = TextEditingController(text: '3');
  final _reps = TextEditingController(text: '10');
  final _rest = TextEditingController(text: '30');
  final _equipment = TextEditingController();
  final _tips = TextEditingController();
  final _mistakes = TextEditingController();
  final _easier = TextEditingController();
  final _harder = TextEditingController();
  final _videoUrl = TextEditingController();
  String? _imageUrl;
  String _sportId = 'football';
  String? _categoryId;
  ExerciseLevel _level = ExerciseLevel.beginner;
  CountingUnit _unit = CountingUnit.reps;
  TrackingMode _tracking = TrackingMode.repetitions;
  AutoCountKind _auto = AutoCountKind.none;
  bool _active = true;

  bool get _isNew => widget.exerciseId == 'new';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_isNew) {
      final repo = ref.read(contentRepositoryProvider);
      final e = await repo.getExercise(widget.exerciseId);
      final videos = await repo.videosFor(widget.exerciseId);
      if (e != null) {
        _original = e;
        _name.text = e.name;
        _description.text = e.description;
        _objective.text = e.objective;
        _minAge.text = '${e.minAge}';
        _maxAge.text = '${e.maxAge}';
        _duration.text = '${e.durationSeconds}';
        _sets.text = '${e.sets}';
        _reps.text = '${e.reps}';
        _rest.text = '${e.restSeconds}';
        _equipment.text = e.equipment.join('\n');
        _tips.text = e.technicalTips.join('\n');
        _mistakes.text = e.commonMistakes.join('\n');
        _easier.text = e.easierVariants.join('\n');
        _harder.text = e.harderVariants.join('\n');
        _imageUrl = e.coverImageUrl;
        _sportId = e.sportId;
        _categoryId = e.categoryId;
        _level = e.level;
        _unit = e.countingUnit;
        _tracking = e.trackingMode;
        _auto = e.autoCountKind;
        _active = e.isActive;
      }
      if (videos.isNotEmpty) {
        _video = videos.first;
        _videoUrl.text = videos.first.url;
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  List<String> _lines(TextEditingController c) =>
      c.text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

  int _int(TextEditingController c, int fallback) => int.tryParse(c.text.trim()) ?? fallback;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scegli una categoria.')));
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(contentRepositoryProvider);
    final id = _original?.id ?? 'ex_${DateTime.now().millisecondsSinceEpoch}';
    final exercise = Exercise(
      id: id,
      sportId: _sportId,
      categoryId: _categoryId!,
      name: _name.text.trim(),
      description: _description.text.trim(),
      objective: _objective.text.trim(),
      level: _level,
      minAge: _int(_minAge, 6),
      maxAge: _int(_maxAge, 99),
      durationSeconds: _int(_duration, 45),
      sets: _int(_sets, 3),
      reps: _int(_reps, 10),
      restSeconds: _int(_rest, 30),
      equipment: _lines(_equipment),
      technicalTips: _lines(_tips),
      commonMistakes: _lines(_mistakes),
      easierVariants: _lines(_easier),
      harderVariants: _lines(_harder),
      coverImageUrl: _imageUrl,
      countingUnit: _unit,
      trackingMode: _unit == CountingUnit.seconds ? TrackingMode.timed : _tracking,
      autoCountKind: _auto,
      isActive: _active,
      sortOrder: _original?.sortOrder ?? 99,
    );
    try {
      await repo.saveExercise(exercise);
      final url = _videoUrl.text.trim();
      if (url.isEmpty && _video != null) {
        await repo.deleteVideo(_video!.id);
      } else if (url.isNotEmpty && url != _video?.url) {
        await repo.saveVideo(
          ExerciseVideo(
            id: _video?.id ?? 'vid_$id',
            exerciseId: id,
            url: url,
            title: 'Video dimostrativo',
            source: 'admin',
          ),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Esercizio salvato')));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore nel salvataggio: $e')));
      }
    }
  }

  Future<void> _pickImage() async {
    final r = await pickAndUploadImage('exercises');
    if (r == null || !mounted) return;
    if (r.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(r.error!)));
    } else {
      setState(() => _imageUrl = r.url);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingView());
    final sports = ref.watch(allSportsProvider).value ?? const <Sport>[];
    final cats = ref.watch(categoriesProvider(_sportId)).value ?? const <ExerciseCategory>[];
    final t = Theme.of(context).textTheme;
    if (_categoryId != null && cats.isNotEmpty && !cats.any((c) => c.id == _categoryId)) _categoryId = null;

    Widget num(TextEditingController c, String label) => Expanded(
      child: TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label),
        validator: (v) => (int.tryParse(v ?? '') == null) ? 'Numero' : null,
      ),
    );
    Widget lines(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        minLines: 2,
        maxLines: 6,
        decoration: InputDecoration(labelText: label, helperText: 'Una voce per riga', alignLabelWithHint: true),
      ),
    );
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Nuovo esercizio' : 'Modifica esercizio'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(onPressed: _saving ? null : _save, child: const Text('Salva')),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Informazioni', style: t.titleMedium),
                gap,
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nome esercizio *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Obbligatorio' : null,
                ),
                gap,
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: sports.any((s) => s.id == _sportId) ? _sportId : null,
                        decoration: const InputDecoration(labelText: 'Sport'),
                        items: [for (final s in sports) DropdownMenuItem(value: s.id, child: Text(s.name))],
                        onChanged: (v) => setState(() {
                          _sportId = v ?? _sportId;
                          _categoryId = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(_sportId),
                        initialValue: _categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Categoria'),
                        items: [for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name))],
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                    ),
                  ],
                ),
                gap,
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Descrizione'),
                ),
                gap,
                TextFormField(
                  controller: _objective,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Obiettivo'),
                ),
                gap,
                Row(
                  children: [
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
                    num(_minAge, 'Età minima'),
                    const SizedBox(width: 12),
                    num(_maxAge, 'Età massima'),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Parametri', style: t.titleMedium),
                gap,
                Row(
                  children: [
                    num(_sets, 'Serie'),
                    const SizedBox(width: 12),
                    num(_reps, 'Ripetizioni'),
                    const SizedBox(width: 12),
                    num(_duration, 'Durata serie (s)'),
                    const SizedBox(width: 12),
                    num(_rest, 'Recupero (s)'),
                  ],
                ),
                gap,
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<CountingUnit>(
                        isExpanded: true,
                        initialValue: _unit,
                        decoration: const InputDecoration(labelText: 'Cosa si conta'),
                        items: [for (final u in CountingUnit.values) DropdownMenuItem(value: u, child: Text(u.label))],
                        onChanged: (v) => setState(() => _unit = v ?? _unit),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<AutoCountKind>(
                        initialValue: _auto,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Riconoscimento fotocamera'),
                        items: [for (final a in AutoCountKind.values) DropdownMenuItem(value: a, child: Text(a.label))],
                        onChanged: (v) => setState(() => _auto = v ?? _auto),
                      ),
                    ),
                  ],
                ),
                if (_unit != CountingUnit.seconds)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Serie a tempo'),
                    subtitle: const Text(
                      'La serie termina allo scadere della durata invece che al raggiungimento delle ripetizioni.',
                    ),
                    value: _tracking == TrackingMode.timed,
                    onChanged: (v) => setState(() => _tracking = v ? TrackingMode.timed : TrackingMode.repetitions),
                  ),
                const SizedBox(height: 24),
                Text('Contenuti tecnici', style: t.titleMedium),
                gap,
                lines(_equipment, 'Attrezzatura necessaria'),
                lines(_tips, 'Indicazioni tecniche'),
                lines(_mistakes, 'Errori da evitare'),
                lines(_easier, 'Varianti più facili'),
                lines(_harder, 'Varianti più difficili'),
                const SizedBox(height: 12),
                Text('Media', style: t.titleMedium),
                gap,
                TextFormField(
                  controller: _videoUrl,
                  decoration: const InputDecoration(
                    labelText: 'URL del video dimostrativo (MP4)',
                    helperText: 'Usa solo video di tua proprietà o con licenza che ne consenta l\'uso.',
                  ),
                ),
                gap,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 160,
                      height: 100,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: CoverArt(imageUrl: _imageUrl, iconKey: 'soccer', iconSize: 32),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.upload),
                            label: const Text('Carica immagine'),
                          ),
                          if (_imageUrl != null)
                            TextButton(
                              onPressed: () => setState(() => _imageUrl = null),
                              child: const Text('Rimuovi immagine'),
                            ),
                          Text('Senza immagine viene usata una copertina grafica automatica.', style: t.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Visibile agli utenti'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
                const SizedBox(height: 12),
                FilledButton(onPressed: _saving ? null : _save, child: const Text('SALVA ESERCIZIO')),
                const SizedBox(height: 8),
                Text(
                  'Le modifiche sono subito visibili nell\'app.',
                  style: t.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
