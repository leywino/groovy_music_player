import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Tasteful, consistent haptics for meaningful actions only.
abstract final class GroovyHaptics {
  static void tap() => HapticFeedback.selectionClick();

  static void toggle() => HapticFeedback.lightImpact();

  static void action() => HapticFeedback.mediumImpact();
}

/// A tappable surface with ink feedback, a subtle press scale and a semantic
/// button role. Replaces bare [GestureDetector]s on cards and tiles.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.semanticLabel,
    this.haptic = true,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final bool haptic;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _activate() {
    if (widget.haptic) GroovyHaptics.tap();
    widget.onTap?.call();
  }

  void _longPress() {
    if (widget.haptic) GroovyHaptics.action();
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.enabled && widget.onTap != null;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadii.lg);
    Widget surface = InkWell(
      onTap: interactive ? _activate : null,
      onLongPress: interactive ? _longPress : null,
      onHighlightChanged: interactive ? _setPressed : null,
      borderRadius: radius,
      child: widget.child,
    );
    if (interactive) {
      surface = AnimatedScale(
        scale: _pressed ? 0.975 : 1,
        duration: AppMotion.scale(context, AppMotion.micro),
        curve: AppMotion.curve,
        child: surface,
      );
    }
    return Semantics(
      button: interactive,
      label: widget.semanticLabel,
      onTap: interactive ? _activate : null,
      onLongPress: interactive && widget.onLongPress != null
          ? _longPress
          : null,
      // The label already describes the card; excluding descendants avoids
      // announcing the title, artist and image twice.
      excludeSemantics: widget.semanticLabel != null,
      child: Material(color: Colors.transparent, child: surface),
    );
  }
}
