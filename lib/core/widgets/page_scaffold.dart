import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../layout/breakpoints.dart';

/// Contenitore standard delle pagine: padding adattivo e larghezza massima
/// per non avere righe di testo troppo lunghe su PC.
class PageBody extends ConsumerWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 1360, this.padding});

  final List<Widget> children;
  final double maxWidth;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = Breakpoints.of(context, isTv: ref.watch(isTvProvider));
    final p = Breakpoints.pagePadding(kind);
    return SingleChildScrollView(
      padding: padding ?? EdgeInsets.fromLTRB(p, 8, p, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
  }
}

/// Griglia responsiva che non usa scroll proprio (va dentro PageBody).
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 220,
    this.spacing = 14,
    this.aspectRatio = 1.25,
    this.maxColumns = 6,
  });

  final List<Widget> children;
  final double minTileWidth;
  final double spacing;
  final double aspectRatio;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = Breakpoints.gridColumns(c.maxWidth, minTileWidth: minTileWidth).clamp(1, maxColumns);
        final w = (c.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [for (final child in children) SizedBox(width: w, height: w / aspectRatio, child: child)],
        );
      },
    );
  }
}
