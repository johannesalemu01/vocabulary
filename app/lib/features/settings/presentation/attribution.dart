import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';

Future<void> openExternal(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Data credits required by Wordnik, Merriam-Webster and Wiktionary (CC BY-SA).
class AttributionBlock extends StatefulWidget {
  const AttributionBlock({super.key});

  @override
  State<AttributionBlock> createState() => _AttributionBlockState();
}

class _AttributionBlockState extends State<AttributionBlock> {
  final _recognizers = <TapGestureRecognizer>[];

  TapGestureRecognizer _link(String url) {
    final recognizer = TapGestureRecognizer()..onTap = () => openExternal(url);
    _recognizers.add(recognizer);
    return recognizer;
  }

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();

    final c = context.colors;
    final t = context.text;
    final link = TextStyle(color: c.accent, decoration: TextDecoration.underline, decorationColor: c.accent);

    return Column(
      children: [
        Semantics(
          link: true,
          label: 'Powered by Wordnik, opens wordnik.com',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => openExternal(AppConfig.wordnikUrl),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.hairline),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Powered by ', style: t.caption),
                  Text('Wordnik', style: t.caption.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Definitions and audio from '),
              TextSpan(text: 'Merriam-Webster', style: link, recognizer: _link(AppConfig.merriamWebsterUrl)),
              const TextSpan(text: '’s Learner’s and Collegiate dictionaries.'),
            ],
          ),
          textAlign: TextAlign.center,
          style: t.caption.copyWith(height: 1.5),
        ),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Additional data from Wiktionary via the '),
              TextSpan(text: 'Free Dictionary API', style: link, recognizer: _link(AppConfig.freeDictionaryUrl)),
              const TextSpan(text: ', licensed '),
              TextSpan(text: 'CC BY-SA 3.0', style: link, recognizer: _link(AppConfig.wiktionaryLicenseUrl)),
              const TextSpan(text: '.'),
            ],
          ),
          textAlign: TextAlign.center,
          style: t.caption.copyWith(height: 1.5),
        ),
      ],
    );
  }
}
