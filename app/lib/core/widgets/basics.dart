import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'pressable.dart';

/// 11px uppercase label with wide tracking.
class MicroLabel extends StatelessWidget {
  const MicroLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: context.text.micro.copyWith(color: color),
      );
}

class WordChip extends StatelessWidget {
  const WordChip(this.label, {super.key, this.onTap, this.semanticLabel});

  final String label;

  /// Makes the chip a button, e.g. to look the word up.
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: context.text.body.copyWith(fontSize: 14, height: 1.2)),
    );
    if (onTap == null) return chip;
    return Pressable(onTap: onTap, semanticLabel: semanticLabel ?? label, child: chip);
  }
}

/// Flame + "12 day streak".
class StreakPill extends StatelessWidget {
  const StreakPill({super.key, required this.days, this.large = false});

  final int days;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = large ? 15.0 : 13.0;
    return Semantics(
      label: '$days day streak',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: large ? 16 : 12, vertical: large ? 8 : 6),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.flame, size: large ? 18 : 15, color: c.accent),
            const SizedBox(width: 6),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$days',
                    style: TextStyle(fontWeight: FontWeight.w600, color: c.ink),
                  ),
                  TextSpan(
                    text: large ? '-day streak' : ' day streak',
                    style: TextStyle(color: large ? c.ink : c.subtle),
                  ),
                ],
              ),
              style: TextStyle(fontFamily: AppFonts.body, fontSize: size),
            ),
          ],
        ),
      ),
    );
  }
}

/// N thin pills; the first [filled] are ink-colored.
class SegmentedProgress extends StatelessWidget {
  const SegmentedProgress({super.key, required this.total, required this.filled});

  final int total;
  final int filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: 'Question ${filled.clamp(1, total)} of $total',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: total > 6 ? 20 : 32,
              height: 6,
              decoration: BoxDecoration(
                color: i < filled ? c.ink : c.hairline,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Large serif screen title with an optional subtitle.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: context.text.screenTitle)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: context.text.secondary),
          ],
        ],
      );
}

/// Rounded, hairline-bordered group of rows, like the settings sections.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.hairline),
        color: c.surfaceRaised,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.hairline),
            children[i],
          ],
        ],
      ),
    );
  }
}
