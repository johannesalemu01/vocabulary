import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'pressable.dart';

enum PillButtonStyle { primary, secondary }

/// Full-width 56px pill button.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = PillButtonStyle.primary,
    this.trailing,
    this.alignStart = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillButtonStyle style;

  /// Shown at the end, e.g. "5 questions →".
  final Widget? trailing;

  /// Left-align the label (used when there's a trailing widget).
  final bool alignStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final primary = style == PillButtonStyle.primary;
    final foreground = primary ? c.actionForeground : c.ink;
    final labelText = Text(label, style: context.text.button.copyWith(color: foreground));
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Pressable(
        onTap: onPressed,
        semanticLabel: label,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: primary ? c.actionBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: primary ? null : Border.all(color: c.hairline),
          ),
          child: Row(
            mainAxisAlignment: alignStart ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
            children: [
              if (alignStart) Expanded(child: labelText) else labelText,
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

enum CircleIconStyle { outline, accent }

/// 44×44 round icon button with a hairline border, or the accent-tinted variant used for audio.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.style = CircleIconStyle.outline,
    this.size = 44,
    this.iconSize = 22,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final CircleIconStyle style;
  final double size;
  final double iconSize;

  /// Overrides the icon color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = style == CircleIconStyle.accent;
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      pressedScale: 0.94,
      haptic: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: accent ? c.accentTint : Colors.transparent,
          border: accent ? null : Border.all(color: c.hairline),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: iconSize, color: color ?? (accent ? c.accent : c.ink)),
      ),
    );
  }
}
