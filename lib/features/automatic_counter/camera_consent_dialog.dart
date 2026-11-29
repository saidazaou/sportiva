import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/models.dart';

/// Richiesta di consenso PRIMA di accendere la fotocamera.
/// Per i profili junior (sotto i 14 anni) serve la conferma di un genitore.
Future<bool> showCameraConsentDialog(BuildContext context, UserProfile? profile) async {
  var parentOk = false;
  final needsParent = profile?.isMinor ?? false;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        icon: const Icon(Icons.videocam_outlined, color: AppColors.lime, size: 36),
        title: const Text('Conteggio con la fotocamera'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Point(Icons.phone_android, 'Le immagini vengono analizzate solo sul dispositivo.'),
            const _Point(Icons.no_photography_outlined, 'Nessun video o foto viene registrato o inviato.'),
            const _Point(Icons.touch_app_outlined, 'Puoi correggere il conteggio a mano in ogni momento.'),
            const _Point(Icons.power_settings_new, 'La fotocamera si spegne quando chiudi l\'esercizio.'),
            if (needsParent) ...[
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: parentOk,
                onChanged: (v) => setState(() => parentOk = v ?? false),
                title: const Text('Sono un genitore / tutore e acconsento all\'uso della fotocamera'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No, grazie')),
          FilledButton(
            onPressed: needsParent && !parentOk ? null : () => Navigator.pop(context, true),
            child: const Text('Consenti'),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.lime),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
