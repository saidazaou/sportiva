import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Card cliccabile e selezionabile con tastiera / telecomando TV.
/// Quando ha il focus mostra un bordo lime e un leggero ingrandimento.
class FocusCard extends StatefulWidget {
  const FocusCard({
    super.key,
    required this.child,
    this.onTap,
    this.color = AppColors.surface,
    this.radius = AppTheme.radius,
    this.padding = EdgeInsets.zero,
    this.autofocus = false,
    this.semanticLabel,
    this.gradient,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool autofocus;
  final String? semanticLabel;
  final Gradient? gradient;

  @override
  State<FocusCard> createState() => _FocusCardState();
}

class _FocusCardState extends State<FocusCard> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final scale = _pressed ? 0.98 : (_focused ? 1.035 : (_hovered ? 1.01 : 1.0));
    return Semantics(
      button: enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: enabled,
        autofocus: widget.autofocus,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.gameButtonA): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: widget.onTap,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: widget.padding,
              decoration: BoxDecoration(
                color: widget.gradient == null ? widget.color : null,
                gradient: widget.gradient,
                borderRadius: BorderRadius.circular(widget.radius),
                border: Border.all(
                  color: _focused ? AppColors.lime : (_hovered ? AppColors.outline : Colors.transparent),
                  width: _focused ? 3 : 1,
                ),
                boxShadow: _focused
                    ? [BoxShadow(color: AppColors.lime.withValues(alpha: 0.28), blurRadius: 24, spreadRadius: 1)]
                    : null,
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(widget.radius - 1), child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
