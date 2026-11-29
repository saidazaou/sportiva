/// Configurazione letta al momento della compilazione tramite `--dart-define`.
///
/// Le credenziali Supabase NON vanno mai scritte nel codice: passale così
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJ...
/// oppure con `--dart-define-from-file=config/supabase.json` (vedi README).
/// Se mancano, l'app funziona in modalità locale (solo su questo dispositivo).
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Bucket di Supabase Storage per immagini e video caricati dall'admin.
  static const storageBucket = String.fromEnvironment('SUPABASE_BUCKET', defaultValue: 'exercise-media');

  /// Forza l'interfaccia TV (utile per provarla su PC o browser).
  static const forceTv = bool.fromEnvironment('FORCE_TV');

  static bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static const appName = 'Sportiva';
  static const appTagline = 'Training Coach';
}
