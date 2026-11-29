import 'json_utils.dart';

class ExerciseCategory {
  const ExerciseCategory({
    required this.id,
    required this.sportId,
    required this.name,
    this.description = '',
    this.iconKey = 'star',
    this.sortOrder = 0,
  });

  final String id;
  final String sportId;
  final String name;
  final String description;
  final String iconKey;
  final int sortOrder;

  Map<String, Object?> toMap() => {
    'id': id,
    'sport_id': sportId,
    'name': name,
    'description': description,
    'icon_key': iconKey,
    'sort_order': sortOrder,
  };

  factory ExerciseCategory.fromMap(Map<String, Object?> m) => ExerciseCategory(
    id: m['id'] as String,
    sportId: m['sport_id'] as String,
    name: m['name'] as String? ?? '',
    description: m['description'] as String? ?? '',
    iconKey: m['icon_key'] as String? ?? 'star',
    sortOrder: toInt(m['sort_order']),
  );
}
