import 'enums.dart';
import 'json_utils.dart';

class UserProfile {
  const UserProfile({
    required this.userId,
    required this.displayName,
    this.age,
    this.favoriteSportId = 'football',
    this.level = ExerciseLevel.beginner,
    this.goal = 'Migliorare la tecnica',
    this.parentalConsent = false,
    this.cameraConsent = false,
    this.syncEnabled = true,
    required this.updatedAt,
  });

  final String userId;
  final String displayName;
  final int? age;
  final String favoriteSportId;
  final ExerciseLevel level;
  final String goal;

  /// Per i minori di 14 anni alcune funzioni (fotocamera, sincronizzazione)
  /// richiedono il consenso di un genitore.
  final bool parentalConsent;
  final bool cameraConsent;
  final bool syncEnabled;
  final DateTime updatedAt;

  static const minorAgeThreshold = 14;
  bool get isMinor => age != null && age! < minorAgeThreshold;

  /// La sincronizzazione online di un minore richiede il consenso del genitore.
  bool get canSync => syncEnabled && (!isMinor || parentalConsent);

  UserProfile copyWith({
    String? displayName,
    int? age,
    String? favoriteSportId,
    ExerciseLevel? level,
    String? goal,
    bool? parentalConsent,
    bool? cameraConsent,
    bool? syncEnabled,
  }) => UserProfile(
    userId: userId,
    displayName: displayName ?? this.displayName,
    age: age ?? this.age,
    favoriteSportId: favoriteSportId ?? this.favoriteSportId,
    level: level ?? this.level,
    goal: goal ?? this.goal,
    parentalConsent: parentalConsent ?? this.parentalConsent,
    cameraConsent: cameraConsent ?? this.cameraConsent,
    syncEnabled: syncEnabled ?? this.syncEnabled,
    updatedAt: DateTime.now(),
  );

  Map<String, Object?> toMap() => {
    'user_id': userId,
    'display_name': displayName,
    'age': age,
    'favorite_sport_id': favoriteSportId,
    'level': level.name,
    'goal': goal,
    'parental_consent': parentalConsent,
    'camera_consent': cameraConsent,
    'sync_enabled': syncEnabled,
    'updated_at': iso(updatedAt),
  };

  factory UserProfile.fromMap(Map<String, Object?> m) => UserProfile(
    userId: m['user_id'] as String,
    displayName: m['display_name'] as String? ?? '',
    age: toIntOrNull(m['age']),
    favoriteSportId: m['favorite_sport_id'] as String? ?? 'football',
    level: enumByName(ExerciseLevel.values, m['level'], ExerciseLevel.beginner),
    goal: m['goal'] as String? ?? '',
    parentalConsent: toBool(m['parental_consent']),
    cameraConsent: toBool(m['camera_consent']),
    syncEnabled: toBool(m['sync_enabled'], true),
    updatedAt: toDate(m['updated_at']),
  );
}
