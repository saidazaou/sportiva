import 'dart:math';

/// Punti del corpo usati dai rilevatori (sottoinsieme dei 33 di ML Kit).
enum BodyPoint {
  nose,
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
}

class Landmark {
  const Landmark(this.x, this.y, [this.likelihood = 1]);
  final double x;
  final double y;
  final double likelihood;
}

/// Un fotogramma analizzato: posizione dei punti del corpo (coordinate
/// immagine, y cresce verso il basso) e istante in millisecondi.
class PoseFrame {
  const PoseFrame(this.points, this.timestampMs);

  final Map<BodyPoint, Landmark> points;
  final int timestampMs;

  static const minLikelihood = 0.5;

  Landmark? operator [](BodyPoint p) {
    final l = points[p];
    return (l != null && l.likelihood >= minLikelihood) ? l : null;
  }

  bool hasAll(Iterable<BodyPoint> required) => required.every((p) => this[p] != null);

  /// Angolo in gradi nel vertice [b] formato dai segmenti b→a e b→c.
  static double angle(Landmark a, Landmark b, Landmark c) {
    final v1x = a.x - b.x, v1y = a.y - b.y;
    final v2x = c.x - b.x, v2y = c.y - b.y;
    final dot = v1x * v2x + v1y * v2y;
    final m = sqrt(v1x * v1x + v1y * v1y) * sqrt(v2x * v2x + v2y * v2y);
    if (m == 0) return 180;
    return acos((dot / m).clamp(-1.0, 1.0)) * 180 / pi;
  }

  static double distance(Landmark a, Landmark b) => sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));

  static Landmark mid(Landmark a, Landmark b) => Landmark((a.x + b.x) / 2, (a.y + b.y) / 2);
}
