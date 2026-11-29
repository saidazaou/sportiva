import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cover_art.dart';
import '../../../core/widgets/focus_card.dart';
import '../../../data/models/models.dart';

class SportCard extends StatelessWidget {
  const SportCard({super.key, required this.sport, required this.onTap, this.subtitle, this.autofocus = false});

  final Sport sport;
  final VoidCallback onTap;
  final String? subtitle;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.fromHex(sport.colorHex);
    return FocusCard(
      autofocus: autofocus,
      onTap: onTap,
      semanticLabel: sport.name,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CoverArt(imageUrl: sport.imageUrl, iconKey: sport.iconKey, color: color, seed: sport.sortOrder, iconSize: 64),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(sport.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
