import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/basics.dart';
import '../../offline/offline_providers.dart';
import '../../streak/streak_providers.dart';
import '../settings_providers.dart';
import 'attribution.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final streak = ref.watch(streakProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          children: [
            const ScreenHeader(title: 'Settings'),
            const SizedBox(height: 32),
            const MicroLabel('Your progress'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _StatCard(label: 'Current streak', days: streak.current)),
                const SizedBox(width: 16),
                Expanded(child: _StatCard(label: 'Best streak', days: streak.best)),
              ],
            ),
            const SizedBox(height: 32),
            const MicroLabel('Reminder'),
            const SizedBox(height: 12),
            GroupCard(
              children: [
                _Row(
                  icon: LucideIcons.bell,
                  title: 'Daily reminder',
                  trailing: Switch.adaptive(
                    value: settings.reminderEnabled,
                    activeTrackColor: context.colors.ink,
                    onChanged: (enabled) => _toggleReminder(context, ref, enabled),
                  ),
                  onTap: () => _toggleReminder(context, ref, !settings.reminderEnabled),
                ),
                _Row(
                  icon: LucideIcons.clock,
                  title: 'Time',
                  enabled: settings.reminderEnabled,
                  trailing: _Value(settings.reminderTime.format(context), chevron: true),
                  onTap: settings.reminderEnabled ? () => _pickTime(context, ref) : null,
                ),
              ],
            ),
            const SizedBox(height: 32),
            const MicroLabel('Appearance'),
            const SizedBox(height: 12),
            _ThemeSelector(
              value: settings.themeMode,
              onChanged: (mode) => ref.read(settingsProvider.notifier).setThemeMode(mode),
            ),
            const SizedBox(height: 32),
            const MicroLabel('Offline'),
            const SizedBox(height: 12),
            const _OfflineSection(),
            const SizedBox(height: 32),
            const MicroLabel('About'),
            const SizedBox(height: 12),
            GroupCard(
              children: [
                _Row(
                  icon: LucideIcons.info,
                  title: 'About WordDaily',
                  trailing: const _Value('', chevron: true),
                  onTap: () => context.push('/settings/about'),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const AttributionBlock(),
            const SizedBox(height: 20),
            Text(
              'Version ${AppConfig.appVersion}',
              textAlign: TextAlign.center,
              style: context.text.micro.copyWith(letterSpacing: 0, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleReminder(BuildContext context, WidgetRef ref, bool enabled) async {
    final granted = await ref.read(settingsProvider.notifier).setReminderEnabled(enabled);
    if (!granted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Allow notifications for WordDaily in your phone’s settings to get reminders.')),
      );
    }
  }

  Future<void> _pickTime(BuildContext context, WidgetRef ref) async {
    final current = ref.read(settingsProvider).reminderTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: current,
      helpText: 'Remind me at',
    );
    if (picked != null) await ref.read(settingsProvider.notifier).setReminderTime(picked);
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.days});

  final String label;
  final int days;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.hairline),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.caption),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$days', style: t.screenTitle),
                TextSpan(text: days == 1 ? ' day' : ' days', style: t.body.copyWith(color: c.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.trailing, this.icon, this.onTap, this.enabled = true, this.color});

  final String title;
  final Widget trailing;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool enabled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: c.muted),
                  const SizedBox(width: 12),
                ],
                Expanded(child: Text(title, style: context.text.body.copyWith(color: color ?? c.ink))),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text, {this.chevron = false});

  final String text;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (text.isNotEmpty) Text(text, style: context.text.secondary),
        if (chevron) ...[
          const SizedBox(width: 6),
          Icon(LucideIcons.chevronRight, size: 20, color: c.subtle),
        ],
      ],
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const options = [(ThemeMode.system, 'System'), (ThemeMode.light, 'Light'), (ThemeMode.dark, 'Dark')];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: [
          for (final (mode, label) in options)
            Expanded(
              child: Semantics(
                selected: mode == value,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(mode),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: mode == value ? c.background : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: mode == value
                          ? [BoxShadow(color: c.shadow, blurRadius: 8, offset: const Offset(0, 2), spreadRadius: -4)]
                          : null,
                    ),
                    child: Text(
                      label,
                      style: context.text.secondary.copyWith(
                        fontWeight: FontWeight.w500,
                        color: mode == value ? c.ink : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OfflineSection extends ConsumerWidget {
  const _OfflineSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(offlineUsageProvider);
    final summary = switch (usage) {
      AsyncValue(:final value?) =>
        '${value.words} ${value.words == 1 ? 'word' : 'words'} · ${_formatBytes(value.bytes)}',
      AsyncValue(hasError: true) => 'Unavailable',
      _ => '…',
    };
    return GroupCard(
      children: [
        _Row(title: 'Saved for offline', trailing: _Value(summary)),
        _Row(
          title: 'Clear cache',
          color: context.colors.error,
          trailing: const SizedBox.shrink(),
          onTap: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Clear offline cache?'),
                content: const Text(
                  'Downloaded words, quizzes and audio will be removed. Saved words, your streak and settings stay.',
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                  TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Clear')),
                ],
              ),
            );
            if (confirmed != true) return;
            await clearOfflineCache(ref);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Offline cache cleared')));
            }
          },
        ),
      ],
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
