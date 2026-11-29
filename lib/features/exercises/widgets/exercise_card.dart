import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/cover_art.dart';
import '../../../core/widgets/focus_card.dart';
import '../../../data/models/models.dart';

/// Riga esercizio con copertina, parametri principali e livello.
class ExerciseTile extends StatelessWidget {
  const ExerciseTile({super.key, required this.exercise, required this.onTap, this.iconKey, this.autofocus = false});

  final Exercise exercise;
  final VoidCallback onTap;
  final String? iconKey;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ex = exercise;
    final perSet = ex.countingUnit == CountingUnit.seconds
        ? '${ex.durationSeconds} s'
        : '${ex.reps} ${ex.countingUnit.short}';
    return FocusCard(
      autofocus: autofocus,
      onTap: onTap,
      semanticLabel: ex.name,
      child: SizedBox(
        height: 112,
        child: Row(
          children: [
            SizedBox(
              width: 112,
              child: CoverArt(imageUrl: ex.coverImageUrl, iconKey: iconKey, seed: ex.name.length, iconSize: 36),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ex.name, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(ex.description, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        LevelBadge(ex.level),
                        InfoChip(label: '${ex.sets} × $perSet', icon: Icons.repeat_rounded),
                        InfoChip(label: Fmt.minutesLabel(ex.estimatedTotalSeconds), icon: Icons.timer_outlined),
                        if (ex.supportsCamera)
                          const InfoChip(label: 'Camera', icon: Icons.videocam_outlined, color: AppColors.info),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
