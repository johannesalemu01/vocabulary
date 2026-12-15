import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/buttons.dart';
import 'attribution.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;

    Widget paragraph(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(text, style: t.body.copyWith(color: c.muted)),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CircleIconButton(
                icon: LucideIcons.arrowLeft,
                semanticLabel: 'Back',
                onPressed: () => context.pop(),
              ),
            ),
            const SizedBox(height: 28),
            const ScreenHeader(title: 'About WordDaily'),
            const SizedBox(height: 24),
            paragraph(
              'One carefully chosen English word every day, with its pronunciation, meaning, a real '
              'example sentence and a short quiz to help it stick.',
            ),
            paragraph(
              'There is no account and no tracking. Your saved words, streak and quiz scores are '
              'stored only on this phone.',
            ),
            paragraph(
              'Words you have opened are kept on the device, so they and their audio still work '
              'when you are offline.',
            ),
            const SizedBox(height: 16),
            const MicroLabel('Sources'),
            const SizedBox(height: 16),
            const AttributionBlock(),
            const SizedBox(height: 32),
            GroupCard(
              children: [
                InkWell(
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'WordDaily',
                    applicationVersion: AppConfig.appVersion,
                  ),
                  child: SizedBox(
                    height: 56,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(child: Text('Open-source licenses', style: t.body)),
                          Icon(LucideIcons.chevronRight, size: 20, color: c.subtle),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Version ${AppConfig.appVersion}',
              textAlign: TextAlign.center,
              style: t.micro.copyWith(letterSpacing: 0, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }
}
