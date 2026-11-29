import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/models.dart';
import '../repositories/content_repository.dart';

/// Unico punto di contatto con Supabase. Se le credenziali non sono
/// configurate, [isEnabled] è false e l'app resta in modalità locale.
class SupabaseService implements RemoteContentWriter {
  SupabaseService._();
  static final instance = SupabaseService._();

  bool _ready = false;
  bool get isEnabled => _ready;
  SupabaseClient get client => Supabase.instance.client;

  static const contentTables = [
    'sports',
    'exercise_categories',
    'exercises',
    'exercise_videos',
    'training_programs',
    'program_exercises',
  ];

  Future<void> init() async {
    if (!AppConfig.hasSupabase) return;
    try {
      await Supabase.initialize(url: AppConfig.supabaseUrl, publishableKey: AppConfig.supabaseAnonKey);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  User? get currentUser => _ready ? client.auth.currentUser : null;

  // --------------------------------------------------------- Contenuti
  Future<Map<String, List<Map<String, Object?>>>> pullContent() async {
    final result = <String, List<Map<String, Object?>>>{};
    for (final table in contentTables) {
      final rows = await client.from(table).select();
      result[table] = rows.map((r) => Map<String, Object?>.from(r)).toList();
    }
    return result;
  }

  @override
  Future<void> upsert(String table, Map<String, Object?> row) async {
    if (!_ready || currentUser == null) return;
    await client.from(table).upsert(row);
  }

  @override
  Future<void> delete(String table, String id) async {
    if (!_ready || currentUser == null) return;
    await client.from(table).delete().eq('id', id);
  }

  /// Carica un file nello Storage e restituisce l'URL pubblico.
  Future<String> uploadMedia(String path, Uint8List bytes, {String? contentType}) async {
    final bucket = client.storage.from(AppConfig.storageBucket);
    await bucket.uploadBinary(path, bytes, fileOptions: FileOptions(upsert: true, contentType: contentType));
    return bucket.getPublicUrl(path);
  }

  // ------------------------------------------------------ Dati utente
  Future<void> pushSession(WorkoutSession s, List<WorkoutSessionExercise> items) async {
    await client.from('workout_sessions').upsert(s.toRemoteMap());
    if (items.isNotEmpty) {
      await client.from('workout_session_exercises').upsert(items.map((e) => e.toMap()).toList());
    }
  }

  Future<void> pushProfile(UserProfile p) async {
    // Il ruolo NON viene mai inviato dal client: è gestito solo dal server.
    await client.from('user_profiles').upsert(p.toMap());
  }

  Future<UserRole> fetchRole(String userId) async {
    final row = await client.from('user_profiles').select('role').eq('user_id', userId).maybeSingle();
    return row?['role'] == 'admin' ? UserRole.admin : UserRole.user;
  }

  Future<UserProfile?> fetchProfile(String userId) async {
    final row = await client.from('user_profiles').select().eq('user_id', userId).maybeSingle();
    return row == null ? null : UserProfile.fromMap(Map<String, Object?>.from(row));
  }
}
