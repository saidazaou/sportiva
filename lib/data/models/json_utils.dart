/// Piccoli helper per convertire i dati da/verso mappe JSON (DB locale e Supabase).
List<String> stringList(Object? v) => v is List ? v.map((e) => e.toString()).toList() : const <String>[];

List<int> intList(Object? v) => v is List ? v.map((e) => (e as num).toInt()).toList() : const <int>[];

int toInt(Object? v, [int fallback = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? fallback;

int? toIntOrNull(Object? v) => v == null ? null : (v is num ? v.toInt() : int.tryParse('$v'));

bool toBool(Object? v, [bool fallback = false]) => v is bool ? v : fallback;

DateTime toDate(Object? v) => v is String ? (DateTime.tryParse(v)?.toLocal() ?? DateTime.now()) : DateTime.now();

DateTime? toDateOrNull(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

String iso(DateTime d) => d.toUtc().toIso8601String();

T enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
