import 'enums.dart';
import 'json_utils.dart';

class TrainingProgram {
  const TrainingProgram({
    required this.id,
    required this.sportId,
    required this.name,
    this.description = '',
    this.level = ExerciseLevel.beginner,
    this.estimatedMinutes = 15,
    this.iconKey = 'program',
    this.coverImageUrl,
    this.isFeatured = false,
    this.sortOrder = 0,
  });

  final String id;
  final String sportId;
  final String name;
  final String description;
  final ExerciseLevel level;
  final int estimatedMinutes;
  final String iconKey;
  final String? coverImageUrl;
  final bool isFeatured;
  final int sortOrder;

  Map<String, Object?> toMap() => {
    'id': id,
    'sport_id': sportId,
    'name': name,
    'description': description,
    'level': level.name,
    'estimated_minutes': estimatedMinutes,
    'icon_key': iconKey,
    'cover_image_url': coverImageUrl,
    'is_featured': isFeatured,
    'sort_order': sortOrder,
  };

  factory TrainingProgram.fromMap(Map<String, Object?> m) => TrainingProgram(
    id: m['id'] as String,
    sportId: m['sport_id'] as String,
    name: m['name'] as String? ?? '',
    description: m['description'] as String? ?? '',
    level: enumByName(ExerciseLevel.values, m['level'], ExerciseLevel.beginner),
    estimatedMinutes: toInt(m['estimated_minutes'], 15),
    iconKey: m['icon_key'] as String? ?? 'program',
    coverImageUrl: m['cover_image_url'] as String?,
    isFeatured: toBool(m['is_featured']),
    sortOrder: toInt(m['sort_order']),
  );
}
