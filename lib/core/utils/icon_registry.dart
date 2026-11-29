import 'package:material_ui/material_ui.dart';

/// Le icone sono salvate nel database come stringhe (es. "soccer"), così
/// l'amministratore può sceglierle senza modificare il codice.
abstract final class IconRegistry {
  static const Map<String, IconData> icons = {
    'soccer': Icons.sports_soccer,
    'basketball': Icons.sports_basketball,
    'fitness': Icons.fitness_center,
    'athletics': Icons.directions_run,
    'volleyball': Icons.sports_volleyball,
    'tennis': Icons.sports_tennis,
    'swim': Icons.pool,
    'bike': Icons.directions_bike,
    'warmup': Icons.local_fire_department,
    'ball_control': Icons.blur_circular,
    'dribbling': Icons.alt_route,
    'passing': Icons.swap_horiz,
    'shooting': Icons.sports_score,
    'speed': Icons.bolt,
    'agility': Icons.shuffle,
    'coordination': Icons.grain,
    'endurance': Icons.favorite,
    'technique': Icons.auto_awesome,
    'goalkeeper': Icons.sports_handball,
    'strength': Icons.fitness_center,
    'jump': Icons.height,
    'timer': Icons.timer,
    'star': Icons.star_rounded,
    'trophy': Icons.emoji_events,
    'program': Icons.view_list_rounded,
    'stretch': Icons.self_improvement,
  };

  static IconData of(String? key) => icons[key] ?? Icons.sports;
}
