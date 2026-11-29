import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../remote/supabase_service.dart';
import '../repositories/content_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/workout_repository.dart';

enum SyncState { localOnly, idle, syncing, offline, error }

/// Sincronizzazione offline-first:
/// 1. ogni allenamento viene salvato in locale come "pending";
/// 2. quando c'è connessione (e Supabase è configurato) i pending vengono
///    inviati al server e i contenuti aggiornati vengono scaricati;
/// 3. il ritorno della connessione fa ripartire la sincronizzazione.
class SyncService extends ChangeNotifier {
  SyncService({required this.remote, required this.content, required this.workouts, required this.users});

  final SupabaseService remote;
  final ContentRepository content;
  final WorkoutRepository workouts;
  final UserRepository users;

  SyncState _state = SyncState.localOnly;
  SyncState get state => _state;
  DateTime? lastSync;
  String? lastError;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  void start() {
    if (!remote.isEnabled) return;
    _set(SyncState.idle);
    _sub = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) {
        syncNow();
      } else {
        _set(SyncState.offline);
      }
    });
    syncNow();
  }

  Future<void> syncNow() async {
    if (!remote.isEnabled || _state == SyncState.syncing) return;
    final user = remote.currentUser;
    if (user == null) return;
    _set(SyncState.syncing);
    try {
      final profile = await users.getProfile(user.id);
      // Contenuti: scarica sempre la versione più recente.
      await content.replaceFromRemote(await remote.pullContent());
      // Dati personali: solo se l'utente (o il genitore) lo consente.
      if (profile != null && profile.canSync) {
        await remote.pushProfile(profile);
        for (final s in await workouts.pendingSessions(user.id)) {
          await remote.pushSession(s, await workouts.sessionExercises(s.id));
          await workouts.markSynced(s.id);
        }
      }
      lastSync = DateTime.now();
      lastError = null;
      _set(SyncState.idle);
    } catch (e) {
      lastError = e.toString();
      _set(SyncState.error);
    }
  }

  void _set(SyncState s) {
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
