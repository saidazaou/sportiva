import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../data/models/models.dart';
import '../../data/sync/sync_service.dart';

/// Profilo personale, obiettivi, privacy e gestione dei dati.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(profileProvider).value;
    final goal = ref.watch(goalProvider).value;
    final sports = ref.watch(allSportsProvider).value ?? const <Sport>[];
    final stats = ref.watch(statsProvider);
    final t = Theme.of(context).textTheme;
    if (user == null) return const Scaffold(body: LoadingView());

    final sportName = sports.where((s) => s.id == profile?.favoriteSportId).firstOrNull?.name ?? '—';

    return Scaffold(
      appBar: AppBar(title: const Text('Profilo')),
      body: PageBody(
        maxWidth: 900,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.lime,
                  child: Text(
                    user.displayName.isEmpty ? '?' : user.displayName[0].toUpperCase(),
                    style: const TextStyle(color: AppColors.onLime, fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.displayName, style: t.headlineSmall),
                      Text(user.email, style: t.bodySmall),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          InfoChip(
                            label: user.isAdmin ? 'Amministratore' : 'Atleta',
                            icon: user.isAdmin ? Icons.admin_panel_settings_outlined : Icons.person_outline,
                            color: AppColors.lime,
                          ),
                          if (profile?.isMinor ?? false)
                            const InfoChip(label: 'Profilo junior', icon: Icons.child_care, color: AppColors.info),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Modifica profilo',
                  onPressed: profile == null ? null : () => _editProfile(context, ref, profile, sports),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ResponsiveGrid(
            minTileWidth: 180,
            aspectRatio: 2.4,
            maxColumns: 4,
            children: [
              _InfoBox(label: 'Età', value: profile?.age == null ? '—' : '${profile!.age} anni'),
              _InfoBox(label: 'Sport preferito', value: sportName),
              _InfoBox(label: 'Livello', value: profile?.level.label ?? '—'),
              _InfoBox(label: 'Obiettivo', value: profile?.goal ?? '—'),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader('Obiettivo settimanale'),
          _Card(
            children: [
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: AppColors.lime),
                title: Text(goal == null ? 'Nessun obiettivo' : '${goal.target} · ${goal.type.label}'),
                subtitle: Text('Questa settimana: ${stats.weekSessions} allenamenti, ${stats.weekMinutes} minuti'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editGoal(context, ref, user.id, goal),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader('Privacy e sicurezza'),
          if (profile != null)
            _Card(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.videocam_outlined),
                  title: const Text('Consenso fotocamera'),
                  subtitle: const Text(
                    'Usata solo durante gli esercizi compatibili. Analisi sul dispositivo, nessuna registrazione.',
                  ),
                  value: profile.cameraConsent,
                  onChanged: (v) => ref.read(userRepositoryProvider).saveProfile(profile.copyWith(cameraConsent: v)),
                ),
                if (profile.isMinor)
                  SwitchListTile(
                    secondary: const Icon(Icons.family_restroom),
                    title: const Text('Consenso del genitore'),
                    subtitle: const Text('Necessario per fotocamera e sincronizzazione online dei profili junior.'),
                    value: profile.parentalConsent,
                    onChanged: (v) =>
                        ref.read(userRepositoryProvider).saveProfile(profile.copyWith(parentalConsent: v)),
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.cloud_upload_outlined),
                  title: const Text('Sincronizza i miei allenamenti'),
                  subtitle: Text(
                    profile.isMinor && !profile.parentalConsent
                        ? 'Bloccata finché un genitore non dà il consenso.'
                        : 'Invia gli allenamenti al tuo account online quando c\'è connessione.',
                  ),
                  value: profile.syncEnabled,
                  onChanged: (v) => ref.read(userRepositoryProvider).saveProfile(profile.copyWith(syncEnabled: v)),
                ),
              ],
            ),
          const SizedBox(height: 24),
          const SectionHeader('Dati e sincronizzazione'),
          const _SyncCard(),
          const SizedBox(height: 12),
          _Card(
            children: [
              ListTile(
                leading: const Icon(Icons.science_outlined, color: AppColors.info),
                title: const Text('Genera dati dimostrativi'),
                subtitle: const Text(
                  'Crea allenamenti di esempio, marcati come "Demo", per provare grafici e calendario.',
                ),
                onTap: () async {
                  final ex = await ref
                      .read(contentRepositoryProvider)
                      .watchExercises(sportId: profile?.favoriteSportId ?? 'football')
                      .first;
                  final n = await ref.read(workoutRepositoryProvider).generateDemoData(user.id, ex);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('$n allenamenti dimostrativi creati.')));
                  }
                },
              ),
              if (stats.hasDemoData)
                ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined, color: AppColors.danger),
                  title: const Text('Elimina dati dimostrativi'),
                  onTap: () async {
                    await ref.read(workoutRepositoryProvider).clearDemoData(user.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('Dati dimostrativi eliminati.')));
                    }
                  },
                ),
            ],
          ),
          if (user.isAdmin) ...[
            const SizedBox(height: 24),
            const SectionHeader('Amministrazione'),
            FilledButton.icon(
              onPressed: () => context.push('/admin'),
              icon: const Icon(Icons.admin_panel_settings_outlined),
              label: const Text('Apri pannello amministratore'),
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => ref.read(authProvider).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Esci'),
          ),
          const SizedBox(height: 12),
          Center(child: Text('Sportiva – Training Coach · versione MVP 0.1', style: t.bodySmall)),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context, WidgetRef ref, UserProfile p, List<Sport> sports) async {
    final name = TextEditingController(text: p.displayName);
    final age = TextEditingController(text: p.age?.toString() ?? '');
    var sport = p.favoriteSportId;
    var level = p.level;
    var goal = trainingGoals.contains(p.goal) ? p.goal : trainingGoals.first;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Modifica profilo'),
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
                    controller: age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Età'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: sports.any((s) => s.id == sport) ? sport : null,
                    decoration: const InputDecoration(labelText: 'Sport preferito'),
                    items: [for (final s in sports) DropdownMenuItem(value: s.id, child: Text(s.name))],
                    onChanged: (v) => setState(() => sport = v ?? sport),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ExerciseLevel>(
                    isExpanded: true,
                    initialValue: level,
                    decoration: const InputDecoration(labelText: 'Livello'),
                    items: [for (final l in ExerciseLevel.values) DropdownMenuItem(value: l, child: Text(l.label))],
                    onChanged: (v) => setState(() => level = v ?? level),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: goal,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Obiettivo'),
                    items: [for (final g in trainingGoals) DropdownMenuItem(value: g, child: Text(g))],
                    onChanged: (v) => setState(() => goal = v ?? goal),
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
    if (saved != true) return;
    final newName = name.text.trim().isEmpty ? p.displayName : name.text.trim();
    await ref
        .read(userRepositoryProvider)
        .saveProfile(
          p.copyWith(
            displayName: newName,
            age: int.tryParse(age.text.trim()),
            favoriteSportId: sport,
            level: level,
            goal: goal,
          ),
        );
    await ref.read(authProvider).updateDisplayName(newName);
  }

  Future<void> _editGoal(BuildContext context, WidgetRef ref, String userId, UserGoal? goal) async {
    var type = goal?.type ?? GoalType.weeklySessions;
    var target = goal?.target ?? 3;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Obiettivo settimanale'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<GoalType>(
                segments: const [
                  ButtonSegment(value: GoalType.weeklySessions, label: Text('Allenamenti')),
                  ButtonSegment(value: GoalType.weeklyMinutes, label: Text('Minuti')),
                ],
                selected: {type},
                onSelectionChanged: (s) => setState(() {
                  type = s.first;
                  target = type == GoalType.weeklySessions ? 3 : 60;
                }),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: () =>
                        setState(() => target = (target - (type == GoalType.weeklySessions ? 1 : 10)).clamp(1, 1000)),
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text('$target', style: Theme.of(context).textTheme.headlineMedium),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => setState(() => target += type == GoalType.weeklySessions ? 1 : 10),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annulla')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salva')),
          ],
        ),
      ),
    );
    if (ok == true) await ref.read(userRepositoryProvider).setGoal(userId, type, target);
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
    clipBehavior: Clip.antiAlias,
    child: Material(
      type: MaterialType.transparency,
      child: Column(children: children),
    ),
  );
}

class _SyncCard extends ConsumerWidget {
  const _SyncCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncServiceProvider);
    if (sync.state == SyncState.localOnly) {
      return const _Card(
        children: [
          ListTile(
            leading: Icon(Icons.phone_android, color: AppColors.lime),
            title: Text('Modalità locale'),
            subtitle: Text(
              'Tutti i dati sono salvati su questo dispositivo e funzionano offline. '
              'Per attivare account online e sincronizzazione, configura Supabase (vedi README del progetto).',
            ),
          ),
        ],
      );
    }
    return _Card(
      children: [
        ListTile(
          leading: Icon(
            sync.state == SyncState.error ? Icons.sync_problem_outlined : Icons.cloud_done_outlined,
            color: sync.state == SyncState.error ? AppColors.danger : AppColors.lime,
          ),
          title: Text(switch (sync.state) {
            SyncState.syncing => 'Sincronizzazione in corso…',
            SyncState.offline => 'Offline: sincronizzerò appena torna la connessione',
            SyncState.error => 'Errore di sincronizzazione',
            _ => 'Sincronizzato',
          }),
          subtitle: Text(
            sync.lastSync == null
                ? (sync.lastError ?? 'Mai sincronizzato')
                : 'Ultima sincronizzazione: ${Fmt.relativeDay(sync.lastSync!)}',
          ),
          trailing: IconButton(onPressed: sync.syncNow, icon: const Icon(Icons.sync), tooltip: 'Sincronizza ora'),
        ),
      ],
    );
  }
}
