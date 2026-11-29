import 'dart:math';

import '../../../data/models/enums.dart';
import 'pose_frame.dart';

/// Stato del riconoscimento mostrato sempre all'utente.
enum RecognitionStatus {
  starting('Avvio fotocamera…'),
  noPerson('Nessuna persona rilevata'),
  adjustPosition('Posizionati in modo che si veda tutto il corpo'),
  tracking('Riconoscimento attivo'),
  unsupported('Riconoscimento non disponibile su questo dispositivo'),
  error('Errore della fotocamera');

  const RecognitionStatus(this.label);
  final String label;
}

/// Rilevatore di ripetizioni basato su una macchina a due stati ("su" e
/// "giù") con isteresi: una ripetizione viene contata SOLO quando il
/// movimento completo è stato riconosciuto con punti affidabili.
/// Se il corpo non è visibile non viene contato nulla.
abstract class RepDetector {
  RepDetector();

  factory RepDetector.forKind(AutoCountKind kind) => switch (kind) {
    AutoCountKind.squat => SquatDetector(),
    AutoCountKind.lunge => LungeDetector(),
    AutoCountKind.pushUp => PushUpDetector(),
    AutoCountKind.jump => JumpDetector(),
    AutoCountKind.jumpingJack => JumpingJackDetector(),
    AutoCountKind.none => throw ArgumentError('Esercizio non compatibile con la fotocamera'),
  };

  int count = 0;
  RecognitionStatus status = RecognitionStatus.noPerson;
  bool _down = false;
  int _lastRepMs = -100000;

  /// Intervallo minimo tra due ripetizioni (evita doppi conteggi).
  int get minRepIntervalMs => 350;

  Set<BodyPoint> get requiredPoints;

  /// Suggerimento sul posizionamento della fotocamera.
  String get setupHint => 'Metti il dispositivo a 2–3 metri, di fronte a te, con tutto il corpo inquadrato.';

  /// Restituisce true se questo fotogramma ha generato una nuova ripetizione.
  bool process(PoseFrame? frame) {
    if (frame == null) {
      status = RecognitionStatus.noPerson;
      return false;
    }
    if (!frame.hasAll(requiredPoints)) {
      status = RecognitionStatus.adjustPosition;
      return false;
    }
    status = RecognitionStatus.tracking;
    final phase = evaluate(frame);
    if (phase == null) return false;
    if (phase == MovePhase.down) {
      _down = true;
    } else if (phase == MovePhase.up && _down) {
      _down = false;
      if (frame.timestampMs - _lastRepMs >= minRepIntervalMs) {
        _lastRepMs = frame.timestampMs;
        count++;
        return true;
      }
    }
    return false;
  }

  /// down / up quando il movimento supera le soglie, null nella zona intermedia.
  MovePhase? evaluate(PoseFrame f);

  void reset() {
    count = 0;
    _down = false;
  }
}

/// Fase del movimento riconosciuta in un fotogramma.
enum MovePhase { up, down }

const _leftLeg = [BodyPoint.leftHip, BodyPoint.leftKnee, BodyPoint.leftAnkle];
const _rightLeg = [BodyPoint.rightHip, BodyPoint.rightKnee, BodyPoint.rightAnkle];

double? _jointAngle(PoseFrame f, List<BodyPoint> p) {
  final a = f[p[0]], b = f[p[1]], c = f[p[2]];
  if (a == null || b == null || c == null) return null;
  return PoseFrame.angle(a, b, c);
}

/// Squat: angolo del ginocchio (anca-ginocchio-caviglia).
class SquatDetector extends RepDetector {
  static const downAngle = 105.0;
  static const upAngle = 160.0;

  @override
  Set<BodyPoint> get requiredPoints => {..._leftLeg, ..._rightLeg};

  @override
  MovePhase? evaluate(PoseFrame f) {
    final knee = (_jointAngle(f, _leftLeg)! + _jointAngle(f, _rightLeg)!) / 2;
    if (knee < downAngle) return MovePhase.down;
    if (knee > upAngle) return MovePhase.up;
    return null;
  }
}

/// Affondi: basta che una delle due ginocchia si pieghi sotto la soglia.
class LungeDetector extends RepDetector {
  static const downAngle = 110.0;
  static const upAngle = 155.0;

  @override
  Set<BodyPoint> get requiredPoints => {..._leftLeg, ..._rightLeg};

  @override
  String get setupHint => 'Mettiti di lato rispetto alla fotocamera, a 2–3 metri, con tutto il corpo inquadrato.';

  @override
  MovePhase? evaluate(PoseFrame f) {
    final l = _jointAngle(f, _leftLeg)!, r = _jointAngle(f, _rightLeg)!;
    if (min(l, r) < downAngle) return MovePhase.down;
    if (l > upAngle && r > upAngle) return MovePhase.up;
    return null;
  }
}

/// Piegamenti: angolo del gomito sul lato più visibile.
class PushUpDetector extends RepDetector {
  static const downAngle = 95.0;
  static const upAngle = 150.0;

  static const _left = [BodyPoint.leftShoulder, BodyPoint.leftElbow, BodyPoint.leftWrist];
  static const _right = [BodyPoint.rightShoulder, BodyPoint.rightElbow, BodyPoint.rightWrist];

  @override
  Set<BodyPoint> get requiredPoints => const {};

  @override
  String get setupHint =>
      'Appoggia il dispositivo a terra, di lato, a circa 2 metri: devono vedersi spalla, gomito e polso.';

  @override
  bool process(PoseFrame? frame) {
    // Basta un lato del corpo visibile.
    if (frame != null && !frame.hasAll(_left) && !frame.hasAll(_right)) {
      status = RecognitionStatus.adjustPosition;
      return false;
    }
    return super.process(frame);
  }

  @override
  MovePhase? evaluate(PoseFrame f) {
    final elbow = _jointAngle(f, _left) ?? _jointAngle(f, _right);
    if (elbow == null) return null;
    if (elbow < downAngle) return MovePhase.down;
    if (elbow > upAngle) return MovePhase.up;
    return null;
  }
}

/// Salti: il bacino sale rispetto alla posizione di riferimento di almeno
/// il 25% della lunghezza del busto e poi torna giù.
class JumpDetector extends RepDetector {
  static const airborneRatio = 0.25;
  static const landedRatio = 0.08;

  double? _baseline;

  @override
  Set<BodyPoint> get requiredPoints => const {
    BodyPoint.leftShoulder,
    BodyPoint.rightShoulder,
    BodyPoint.leftHip,
    BodyPoint.rightHip,
  };

  @override
  MovePhase? evaluate(PoseFrame f) {
    final hip = PoseFrame.mid(f[BodyPoint.leftHip]!, f[BodyPoint.rightHip]!);
    final shoulder = PoseFrame.mid(f[BodyPoint.leftShoulder]!, f[BodyPoint.rightShoulder]!);
    final torso = PoseFrame.distance(hip, shoulder);
    if (torso <= 0) return null;
    _baseline ??= hip.y;
    final lift = (_baseline! - hip.y) / torso; // >0 = più in alto
    if (lift > airborneRatio) return MovePhase.down; // "down" = in volo
    if (lift < landedRatio) {
      // A terra: aggiorna lentamente il riferimento (la persona può spostarsi).
      _baseline = _baseline! * 0.85 + hip.y * 0.15;
      return MovePhase.up; // "up" = atterrato → conta
    }
    return null;
  }

  @override
  void reset() {
    super.reset();
    _baseline = null;
  }
}

/// Jumping jack: braccia sopra le spalle e gambe aperte, poi chiusura.
class JumpingJackDetector extends RepDetector {
  @override
  Set<BodyPoint> get requiredPoints => const {
    BodyPoint.leftShoulder,
    BodyPoint.rightShoulder,
    BodyPoint.leftWrist,
    BodyPoint.rightWrist,
    BodyPoint.leftAnkle,
    BodyPoint.rightAnkle,
  };

  @override
  MovePhase? evaluate(PoseFrame f) {
    final ls = f[BodyPoint.leftShoulder]!, rs = f[BodyPoint.rightShoulder]!;
    final lw = f[BodyPoint.leftWrist]!, rw = f[BodyPoint.rightWrist]!;
    final la = f[BodyPoint.leftAnkle]!, ra = f[BodyPoint.rightAnkle]!;
    final shoulderWidth = PoseFrame.distance(ls, rs);
    if (shoulderWidth <= 0) return null;
    final feet = (la.x - ra.x).abs() / shoulderWidth;
    final armsUp = lw.y < ls.y && rw.y < rs.y;
    final armsDown = lw.y > ls.y && rw.y > rs.y;
    if (armsUp && feet > 1.4) return MovePhase.down; // aperto
    if (armsDown && feet < 1.1) return MovePhase.up; // chiuso → conta
    return null;
  }
}
