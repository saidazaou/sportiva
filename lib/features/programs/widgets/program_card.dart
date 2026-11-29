import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/cover_art.dart';
import '../../../core/widgets/focus_card.dart';
import '../../../data/models/models.dart';

class ProgramCard extends StatelessWidget {
  const ProgramCard({super.key, required this.program, required this.onTap, this.exerciseCount});

  final TrainingProgram program;
  final VoidCallback onTap;
  final int? exerciseCount;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return FocusCard(
      onTap: onTap,
      semanticLabel: program.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CoverArt(
                  imageUrl: program.coverImageUrl,
                  iconKey: program.iconKey,
                  seed: program.sortOrder + 7,
                  iconSize: 48,
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: InfoChip(
                    label: '${program.estimatedMinutes} min',
                    icon: Icons.timer_outlined,
                    color: AppColors.lime,
                    filled: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(program.name, style: t.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const Spacer(),
                  Row(
                    children: [
                      LevelBadge(program.level),
                      if (exerciseCount != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text('$exerciseCount esercizi', style: t.bodySmall, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
