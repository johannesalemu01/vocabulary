import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../network/api_client.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'buttons.dart';

/// Centered message with an icon and an optional action. Used for empty and error states.
class MessageState extends StatelessWidget {
  const MessageState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
              child: Icon(icon, size: 26, color: iconColor ?? c.subtle),
            ),
            const SizedBox(height: 20),
            Text(title, textAlign: TextAlign.center, style: context.text.displayLarge.copyWith(fontSize: 28)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: context.text.secondary),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 28),
              SizedBox(
                width: 200,
                child: PillButton(label: actionLabel!, onPressed: onAction),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with friendly copy for the error kind and a retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = error is ApiException && (error as ApiException).isOffline;
    return MessageState(
      icon: offline ? LucideIcons.wifiOff : LucideIcons.cloudOff,
      title: offline ? "You're offline" : 'Something went wrong',
      message: offline
          ? 'Connect to the internet to load this. Words you have opened before stay available offline.'
          : (error is ApiException ? (error as ApiException).message : 'Please try again in a moment.'),
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}

/// Subtle notice that the screen shows cached content.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) =>
      const NoticePill(icon: LucideIcons.wifiOff, text: 'Offline · showing saved content');
}

/// Small rounded note on the surface tint, e.g. "Offline · showing saved content".
class NoticePill extends StatelessWidget {
  const NoticePill({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: c.subtle),
            const SizedBox(width: 8),
            Flexible(child: Text(text, style: context.text.caption)),
          ],
        ),
      ),
    );
  }
}
