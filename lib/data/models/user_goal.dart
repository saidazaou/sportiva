import 'enums.dart';
import 'json_utils.dart';

class UserGoal {
  const UserGoal({
    required this.id,
    required this.userId,
    required this.type,
    required this.target,
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final GoalType type;
  final int target;
  final bool isActive;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'user_id': userId,
    'type': type.name,
    'target': target,
    'is_active': isActive,
    'created_at': iso(createdAt),
  };

  factory UserGoal.fromMap(Map<String, Object?> m) => UserGoal(
    id: m['id'] as String,
    userId: m['user_id'] as String,
    type: enumByName(GoalType.values, m['type'], GoalType.weeklySessions),
    target: toInt(m['target'], 3),
    isActive: toBool(m['is_active'], true),
    createdAt: toDate(m['created_at']),
  );
}
