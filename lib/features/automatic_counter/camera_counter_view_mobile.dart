import 'dart:async';

import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/enums.dart';
import 'camera_support.dart';
import 'domain/pose_frame.dart';
import 'domain/rep_detectors.dart';

/// Anteprima della fotocamera frontale + riconoscimento della posa con ML Kit.
///
/// Privacy: le immagini sono analizzate in memoria, SUL DISPOSITIVO, e mai
/// salvate o inviate. Non viene registrato alcun video.
class CameraCounterView extends StatefulWidget {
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

  /// false = in pausa / recupero: i fotogrammi vengono ignorati.
  final bool active;

  @override
  State<CameraCounterView> createState() => _CameraCounterViewState();
}

class _CameraCounterViewState extends State<CameraCounterView> {
  CameraController? _camera;
  PoseDetector? _poseDetector;
  late final RepDetector _detector = RepDetector.forKind(widget.kind);
  RecognitionStatus _status = RecognitionStatus.starting;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _setStatus(RecognitionStatus s) {
    if (s == _status) return;
    _status = s;
    widget.onStatus(s);
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    widget.onStatus(_status);
    if (!isCameraCountingSupported) {
      _setStatus(RecognitionStatus.unsupported);
      return;
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _setStatus(RecognitionStatus.unsupported);
        return;
      }
      final cam = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cameras.first);
      final controller = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize(); // Qui Android chiede il permesso della fotocamera.
      _poseDetector = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));
      _camera = controller;
      await controller.startImageStream(_onImage);
      _setStatus(RecognitionStatus.noPerson);
    } on CameraException {
      _setStatus(RecognitionStatus.error);
    } catch (_) {
      _setStatus(RecognitionStatus.error);
    }
  }

  Future<void> _onImage(CameraImage image) async {
    if (_busy || !widget.active || _poseDetector == null) return;
    _busy = true;
    try {
      final input = _toInputImage(image);
      if (input == null) {
        _setStatus(RecognitionStatus.error);
        return;
      }
      final poses = await _poseDetector!.processImage(input);
      final frame = poses.isEmpty ? null : _toFrame(poses.first);
      final counted = _detector.process(frame);
      _setStatus(_detector.status);
      if (counted) widget.onRep();
    } catch (_) {
      // Un fotogramma non valido viene semplicemente ignorato.
    } finally {
      _busy = false;
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final cam = _camera;
    if (cam == null || image.planes.length != 1) return null;
    final rotation = InputImageRotationValue.fromRawValue(cam.description.sensorOrientation);
    if (rotation == null) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  PoseFrame _toFrame(Pose pose) {
    final points = <BodyPoint, Landmark>{};
    for (final bp in BodyPoint.values) {
      final lm = pose.landmarks[PoseLandmarkType.values.byName(bp.name)];
      if (lm != null) points[bp] = Landmark(lm.x, lm.y, lm.likelihood);
    }
    return PoseFrame(points, DateTime.now().millisecondsSinceEpoch);
  }

  @override
  void dispose() {
    final cam = _camera;
    _camera = null;
    if (cam != null) {
      unawaited(() async {
        try {
          if (cam.value.isStreamingImages) await cam.stopImageStream();
        } catch (_) {}
        await cam.dispose();
      }());
    }
    _poseDetector?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cam = _camera;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: AppColors.black,
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: cam == null || !cam.value.isInitialized
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_status.label, textAlign: TextAlign.center),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: cam.value.previewSize?.height ?? 300,
                        height: cam.value.previewSize?.width ?? 400,
                        child: CameraPreview(cam),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          _detector.setupHint,
                          style: const TextStyle(fontSize: 11, color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
