import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';

class SessionTile extends StatelessWidget {
  const SessionTile({super.key, required this.session});
  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = session;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (s.completed ? AppColors.lime : AppColors.warning).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              s.completed ? Icons.check_rounded : Icons.timelapse_rounded,
              color: s.completed ? AppColors.lime : AppColors.warning,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.relativeDay(s.startedAt)} · ${Fmt.minutesLabel(s.durationSeconds)} · ${s.totalSets} serie'
                  '${s.totalReps > 0 ? ' · ${s.totalReps} rip.' : ''}',
                  style: t.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (s.isDemo) const DemoBadge(text: 'Demo'),
          if (!s.isDemo && s.syncStatus == SyncStatus.synced)
            const Icon(Icons.cloud_done_outlined, size: 18, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
