import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About Groovy')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Image.asset(
                'assets/images/logo.png',
                width: 112,
                height: 112,
                errorBuilder: (_, _, _) => Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    size: 48,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(child: Text('Groovy', style: text.displaySmall)),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Version 3.1.0',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'A local music player built around your files, not a catalogue. '
            'Your library, artwork and listening history live on this device. '
            'No account, no cloud, no tracking.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 22),
          for (final item in const [
            (
              'Gapless-first playback',
              'Built on a native media session with lock-screen and Bluetooth controls.',
            ),
            (
              'Real audio effects',
              'Device equalizer, bass boost and virtualizer on Android, with honest limits on iOS.',
            ),
            (
              'Private insights',
              'Playback statistics are derived from local events and never leave the device.',
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.$1, style: text.titleSmall),
                        const SizedBox(height: 2),
                        Text(item.$2, style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Privacy policy'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LegalTextScreen(
                  title: 'Privacy policy',
                  asset: 'assets/legal/privacy.md',
                ),
              ),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Terms of use'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LegalTextScreen(
                  title: 'Terms of use',
                  asset: 'assets/legal/terms.md',
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Made for people who still own their music.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class LegalTextScreen extends StatelessWidget {
  const LegalTextScreen({super.key, required this.title, required this.asset});
  final String title;
  final String asset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FutureBuilder<String>(
        future: rootBundle.loadString(asset),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('This document is unavailable.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Text(
              snapshot.data!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        },
      ),
    );
  }
}
