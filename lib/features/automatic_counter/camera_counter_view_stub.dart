import 'package:material_ui/material_ui.dart';

import '../../data/models/enums.dart';
import 'domain/rep_detectors.dart';

class CameraCounterView extends StatelessWidget {
  const CameraCounterView({
    super.key,
    required this.kind,
    required this.onRep,
    required this.onStatus,
    this.active = true,
  });

  final AutoCountKind kind;
  final VoidCallback onRep;
  final ValueChanged<RecognitionStatus> onStatus;
  final bool active;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => onStatus(RecognitionStatus.unsupported));
    return const SizedBox.shrink();
  }
}
