import 'enums.dart';
import 'json_utils.dart';

/// Esercizio: sempre collegato a uno sport e a una categoria.
class Exercise {
  const Exercise({
    required this.id,
    required this.sportId,
    required this.categoryId,
    required this.name,
    this.description = '',
    this.objective = '',
    this.level = ExerciseLevel.beginner,
    this.minAge = 6,
    this.maxAge = 99,
    this.durationSeconds = 45,
    this.sets = 3,
    this.reps = 10,
    this.restSeconds = 30,
    this.equipment = const [],
    this.technicalTips = const [],
    this.commonMistakes = const [],
    this.easierVariants = const [],
    this.harderVariants = const [],
    this.coverImageUrl,
    this.countingUnit = CountingUnit.reps,
    this.trackingMode = TrackingMode.repetitions,
    this.autoCountKind = AutoCountKind.none,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String sportId;
  final String categoryId;
  final String name;
  final String description;
  final String objective;
  final ExerciseLevel level;
  final int minAge;
  final int maxAge;

  /// Durata di lavoro di una serie (secondi). Per gli esercizi a tempo è il
  /// conto alla rovescia; per quelli a ripetizioni è una stima.
  final int durationSeconds;
  final int sets;
  final int reps;
  final int restSeconds;
  final List<String> equipment;
  final List<String> technicalTips;
  final List<String> commonMistakes;
  final List<String> easierVariants;
  final List<String> harderVariants;
  final String? coverImageUrl;
  final CountingUnit countingUnit;
  final TrackingMode trackingMode;
  final AutoCountKind autoCountKind;
  final bool isActive;
  final int sortOrder;

  bool get isTimed => trackingMode == TrackingMode.timed;
  bool get supportsCamera => autoCountKind != AutoCountKind.none;

  /// Durata totale stimata (lavoro + recuperi) in secondi.
  int get estimatedTotalSeconds => sets * durationSeconds + (sets - 1).clamp(0, 99) * restSeconds;

  String get ageLabel => maxAge >= 99 ? 'Dai $minAge anni' : '$minAge–$maxAge anni';

  Exercise copyWith({
    String? id,
    String? sportId,
    String? categoryId,
    String? name,
    String? description,
    String? objective,
    ExerciseLevel? level,
    int? minAge,
    int? maxAge,
    int? durationSeconds,
    int? sets,
    int? reps,
    int? restSeconds,
    List<String>? equipment,
    List<String>? technicalTips,
    List<String>? commonMistakes,
    List<String>? easierVariants,
    List<String>? harderVariants,
    String? coverImageUrl,
    CountingUnit? countingUnit,
    TrackingMode? trackingMode,
    AutoCountKind? autoCountKind,
    bool? isActive,
  }) => Exercise(
    id: id ?? this.id,
    sportId: sportId ?? this.sportId,
    categoryId: categoryId ?? this.categoryId,
    name: name ?? this.name,
    description: description ?? this.description,
    objective: objective ?? this.objective,
    level: level ?? this.level,
    minAge: minAge ?? this.minAge,
    maxAge: maxAge ?? this.maxAge,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    sets: sets ?? this.sets,
    reps: reps ?? this.reps,
    restSeconds: restSeconds ?? this.restSeconds,
    equipment: equipment ?? this.equipment,
    technicalTips: technicalTips ?? this.technicalTips,
    commonMistakes: commonMistakes ?? this.commonMistakes,
    easierVariants: easierVariants ?? this.easierVariants,
    harderVariants: harderVariants ?? this.harderVariants,
    coverImageUrl: coverImageUrl ?? this.coverImageUrl,
    countingUnit: countingUnit ?? this.countingUnit,
    trackingMode: trackingMode ?? this.trackingMode,
    autoCountKind: autoCountKind ?? this.autoCountKind,
    isActive: isActive ?? this.isActive,
    sortOrder: sortOrder,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'sport_id': sportId,
    'category_id': categoryId,
    'name': name,
    'description': description,
    'objective': objective,
    'level': level.name,
    'min_age': minAge,
    'max_age': maxAge,
    'duration_seconds': durationSeconds,
    'sets': sets,
    'reps': reps,
    'rest_seconds': restSeconds,
    'equipment': equipment,
    'technical_tips': technicalTips,
    'common_mistakes': commonMistakes,
    'easier_variants': easierVariants,
    'harder_variants': harderVariants,
    'cover_image_url': coverImageUrl,
    'counting_unit': countingUnit.name,
    'tracking_mode': trackingMode.name,
    'auto_count_kind': autoCountKind.name,
    'is_active': isActive,
    'sort_order': sortOrder,
  };

  factory Exercise.fromMap(Map<String, Object?> m) => Exercise(
    id: m['id'] as String,
    sportId: m['sport_id'] as String,
    categoryId: m['category_id'] as String,
    name: m['name'] as String? ?? '',
    description: m['description'] as String? ?? '',
    objective: m['objective'] as String? ?? '',
    level: enumByName(ExerciseLevel.values, m['level'], ExerciseLevel.beginner),
    minAge: toInt(m['min_age'], 6),
    maxAge: toInt(m['max_age'], 99),
    durationSeconds: toInt(m['duration_seconds'], 45),
    sets: toInt(m['sets'], 3),
    reps: toInt(m['reps'], 10),
    restSeconds: toInt(m['rest_seconds'], 30),
    equipment: stringList(m['equipment']),
    technicalTips: stringList(m['technical_tips']),
    commonMistakes: stringList(m['common_mistakes']),
    easierVariants: stringList(m['easier_variants']),
    harderVariants: stringList(m['harder_variants']),
    coverImageUrl: m['cover_image_url'] as String?,
    countingUnit: enumByName(CountingUnit.values, m['counting_unit'], CountingUnit.reps),
    trackingMode: enumByName(TrackingMode.values, m['tracking_mode'], TrackingMode.repetitions),
    autoCountKind: enumByName(AutoCountKind.values, m['auto_count_kind'], AutoCountKind.none),
    isActive: toBool(m['is_active'], true),
    sortOrder: toInt(m['sort_order']),
  );
}
