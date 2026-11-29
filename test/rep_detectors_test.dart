import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sportiva/data/models/enums.dart';
import 'package:sportiva/features/automatic_counter/domain/pose_frame.dart';
import 'package:sportiva/features/automatic_counter/domain/rep_detectors.dart';

/// Genera una posa frontale sintetica (coordinate immagine, y verso il basso).
PoseFrame pose({
  double kneeAngle = 175,
  double lift = 0,
  bool armsUp = false,
  double feet = 0.8,
  int t = 0,
  double likelihood = 0.99,
}) {
  const hipY = 300.0, thigh = 100.0;
  final y = hipY - lift;
  // Ginocchio avanti in base all'angolo: caviglia sotto l'anca.
  final rad = (180 - kneeAngle) * pi / 180;
  Landmark l(double x, double yy) => Landmark(x, yy, likelihood);
  final kneeDx = thigh * sin(rad / 2);
  final kneeY = y + thigh * cos(rad / 2);
  final ankleY = kneeY + thigh * cos(rad / 2);
  return PoseFrame({
    BodyPoint.nose: l(200, y - 180),
    BodyPoint.leftShoulder: l(160, y - 150),
    BodyPoint.rightShoulder: l(240, y - 150),
    BodyPoint.leftElbow: l(140, armsUp ? y - 200 : y - 80),
    BodyPoint.rightElbow: l(260, armsUp ? y - 200 : y - 80),
    BodyPoint.leftWrist: l(130, armsUp ? y - 250 : y - 20),
    BodyPoint.rightWrist: l(270, armsUp ? y - 250 : y - 20),
    BodyPoint.leftHip: l(175, y),
    BodyPoint.rightHip: l(225, y),
    BodyPoint.leftKnee: l(175 + kneeDx, kneeY),
    BodyPoint.rightKnee: l(225 + kneeDx, kneeY),
    BodyPoint.leftAnkle: l(200 - feet * 40, ankleY),
    BodyPoint.rightAnkle: l(200 + feet * 40, ankleY),
  }, t);
}

void main() {
  test('angolo tra tre punti', () {
    expect(PoseFrame.angle(const Landmark(0, 0), const Landmark(0, 1), const Landmark(1, 1)), closeTo(90, 0.01));
  });

  test('squat: conta solo il movimento completo giù → su', () {
    final d = SquatDetector();
    var t = 0;
    for (var rep = 0; rep < 3; rep++) {
      d.process(pose(kneeAngle: 175, t: t += 500));
      d.process(pose(kneeAngle: 130, t: t += 500)); // zona intermedia
      d.process(pose(kneeAngle: 90, t: t += 500)); // giù
      d.process(pose(kneeAngle: 172, t: t += 500)); // su → conta
    }
    expect(d.count, 3);
    // Mezzo squat: non deve contare.
    d.process(pose(kneeAngle: 130, t: t += 500));
    d.process(pose(kneeAngle: 175, t: t += 500));
    expect(d.count, 3);
  });

  test('nessuna persona o corpo non visibile: nessun conteggio', () {
    final d = SquatDetector();
    expect(d.process(null), isFalse);
    expect(d.status, RecognitionStatus.noPerson);
    expect(d.process(pose(kneeAngle: 90, likelihood: 0.2)), isFalse);
    expect(d.status, RecognitionStatus.adjustPosition);
    expect(d.count, 0);
  });

  test('salti: conta decollo e atterraggio', () {
    final d = JumpDetector();
    var t = 0;
    d.process(pose(t: t += 100));
    for (var i = 0; i < 4; i++) {
      d.process(pose(lift: 60, t: t += 300)); // in volo (busto = 150 px → 40%)
      d.process(pose(lift: 0, t: t += 300)); // a terra
    }
    expect(d.count, 4);
  });

  test('jumping jack: apertura e chiusura', () {
    final d = JumpingJackDetector();
    var t = 0;
    for (var i = 0; i < 5; i++) {
      d.process(pose(armsUp: true, feet: 2.5, t: t += 400));
      d.process(pose(armsUp: false, feet: 0.8, t: t += 400));
    }
    expect(d.count, 5);
  });

  test('intervallo minimo evita doppi conteggi', () {
    final d = SquatDetector();
    d.process(pose(kneeAngle: 90, t: 0));
    d.process(pose(kneeAngle: 175, t: 400));
    d.process(pose(kneeAngle: 90, t: 450));
    d.process(pose(kneeAngle: 175, t: 500)); // troppo vicino al precedente
    expect(d.count, 1);
  });

  test('esercizio non compatibile non crea un rilevatore', () {
    expect(() => RepDetector.forKind(AutoCountKind.none), throwsArgumentError);
  });
}
