import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../utils/icon_registry.dart';

/// Immagine di copertina. Se l'amministratore ha impostato un'immagine
/// (URL o file caricato) viene mostrata quella; altrimenti viene disegnata
/// una copertina grafica in stile sportivo, che funziona anche offline.
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    this.imageUrl,
    this.iconKey,
    this.color = AppColors.lime,
    this.seed = 0,
    this.iconSize = 56,
    this.showIcon = true,
  });

  final String? imageUrl;
  final String? iconKey;
  final Color color;
  final int seed;
  final double iconSize;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final generated = _GeneratedCover(
      iconKey: iconKey,
      color: color,
      seed: seed,
      iconSize: iconSize,
      showIcon: showIcon,
    );
    final url = imageUrl;
    if (url == null || url.isEmpty) return generated;
    final Widget image;
    if (url.startsWith('data:image')) {
      try {
        image = Image.memory(
          base64Decode(url.split(',').last),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => generated,
        );
      } catch (_) {
        return generated;
      }
    } else {
      image = Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => generated,
        loadingBuilder: (c, child, p) => p == null ? child : generated,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xCC0B0D0E)],
            ),
          ),
        ),
      ],
    );
  }
}

class _GeneratedCover extends StatelessWidget {
  const _GeneratedCover({
    required this.iconKey,
    required this.color,
    required this.seed,
    required this.iconSize,
    required this.showIcon,
  });

  final String? iconKey;
  final Color color;
  final int seed;
  final double iconSize;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(AppColors.surfaceHigh, color, 0.18)!, AppColors.surface, AppColors.black],
        ),
      ),
      child: CustomPaint(
        painter: _PitchPainter(color: color, seed: seed),
        child: showIcon
            ? Align(
                alignment: const Alignment(0.7, -0.1),
                child: Icon(IconRegistry.of(iconKey), size: iconSize, color: color.withValues(alpha: 0.9)),
              )
            : null,
      ),
    );
  }
}

/// Linee in stile campo da gioco + cerchi luminosi.
class _PitchPainter extends CustomPainter {
  _PitchPainter({required this.color, required this.seed});
  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(seed);
    final glow = Paint()
      ..shader = RadialGradient(colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)]).createShader(
        Rect.fromCircle(center: Offset(size.width * 0.78, size.height * 0.4), radius: size.shortestSide * 0.9),
      );
    canvas.drawRect(Offset.zero & size, glow);

    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final cx = size.width * (0.55 + rnd.nextDouble() * 0.25);
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), line);
    canvas.drawCircle(Offset(cx, size.height / 2), size.shortestSide * 0.32, line);
    canvas.drawRect(Rect.fromLTWH(size.width * 0.02, size.height * 0.22, size.width * 0.18, size.height * 0.56), line);

    final stripe = Paint()..color = color.withValues(alpha: 0.10);
    final path = Path()
      ..moveTo(size.width * 0.35, size.height)
      ..lineTo(size.width * 0.55, 0)
      ..lineTo(size.width * 0.62, 0)
      ..lineTo(size.width * 0.42, size.height)
      ..close();
    canvas.drawPath(path, stripe);
  }

  @override
  bool shouldRepaint(covariant _PitchPainter old) => old.color != color || old.seed != seed;
}
