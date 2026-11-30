import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  bool _busy = false;

  static const _pages = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool scan}) async {
    final services = ref.read(servicesProvider);
    setState(() => _busy = true);
    if (scan) {
      if (services.canImportFiles) {
        final imported = await services.importFiles();
        if (imported > 0) await services.scan.run(full: true);
      } else {
        final granted = await services.requestAudioPermission();
        if (granted) {
          await services.scan.run(full: true);
        } else if (mounted) {
          showGroovySnackBar(
            context,
            'You can grant music access later from library management.',
          );
        }
      }
    }
    await services.settings.completeOnboarding();
    // The root listens to settings and swaps to the app shell.
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final services = ref.watch(servicesProvider);
    final isLast = _page == _pages - 1;
    return Scaffold(
      body: SafeArea(
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Column(
            children: [
              FocusTraversalOrder(
                order: NumericFocusOrder(0),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 20, 0),
                  child: Row(
                    children: [
                      Text(
                        'GROOVY',
                        style: text.labelSmall?.copyWith(
                          letterSpacing: 3,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                      const Spacer(),
                      if (!isLast)
                        FocusTraversalOrder(
                          order: NumericFocusOrder(0),
                          child: TextButton(
                            onPressed: _busy
                                ? null
                                : () => _finish(scan: false),
                            child: const Text('Skip'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (page) => setState(() => _page = page),
                  children: [
                    FocusTraversalGroup(
                      policy: OrderedTraversalPolicy(),
                      child: _IntroPage(
                        icon: Icons.graphic_eq_rounded,
                        eyebrow: 'YOUR LIBRARY, RESPECTED',
                        title: 'Your music.\nYour rules.',
                        body:
                            'Groovy plays the files you already own — FLAC, MP3, ALAC, '
                            'AAC, OGG and more. No catalogue, no account, no streaming.',
                      ),
                    ),
                    FocusTraversalGroup(
                      policy: OrderedTraversalPolicy(),
                      child: _ArtworkPage(),
                    ),
                    FocusTraversalGroup(
                      policy: OrderedTraversalPolicy(),
                      child: _PrivacyPage(),
                    ),
                  ],
                ),
              ),
              FocusTraversalOrder(
                order: NumericFocusOrder(1),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _pages; i++)
                            AnimatedContainer(
                              duration: AppMotion.fast,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _page ? 22 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: i == _page
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      if (isLast) ...[
                        FocusTraversalOrder(
                          order: NumericFocusOrder(0),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _finish(scan: true),
                              icon: _busy
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      services.canImportFiles
                                          ? Icons.file_download_outlined
                                          : Icons.radar_rounded,
                                    ),
                              label: Text(
                                _busy
                                    ? 'Setting up...'
                                    : services.canImportFiles
                                    ? 'Import my music'
                                    : 'Scan my music',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FocusTraversalOrder(
                          order: NumericFocusOrder(1),
                          child: SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _finish(scan: false),
                              child: const Text("I'll do this later"),
                            ),
                          ),
                        ),
                      ] else
                        FocusTraversalOrder(
                          order: NumericFocusOrder(0),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () => _controller.nextPage(
                                duration: AppMotion.medium,
                                curve: AppMotion.curve,
                              ),
                              child: const Text('Continue'),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String eyebrow;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, size: 36, color: scheme.primary),
          ),
          const SizedBox(height: 30),
          Text(
            eyebrow,
            style: text.labelSmall?.copyWith(
              letterSpacing: 1.6,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(title, style: text.displayLarge),
          const SizedBox(height: 18),
          Text(
            body,
            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ArtworkPage extends StatelessWidget {
  const _ArtworkPage();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                children: [
                  Positioned(
                    left: 28,
                    top: 8,
                    child: Transform.rotate(
                      angle: -0.08,
                      child: const ArtworkView(
                        artworkKey: 'onboarding-a',
                        size: 196,
                        radius: 24,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const ArtworkView(
                            artworkKey: 'onboarding-b',
                            size: 54,
                            radius: 12,
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Artwork first', style: text.titleSmall),
                              Text(
                                'Colors from your cover',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text(
            'A player that\nlooks like your taste.',
            style: text.displaySmall,
          ),
          const SizedBox(height: 16),
          Text(
            'Album colors flow into the player, transitions follow the beat of '
            'your interaction, and the controls stay out of the way.',
            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, size: 48, color: scheme.primary),
          const SizedBox(height: 24),
          Text('Offline by\ndesign.', style: text.displayLarge),
          const SizedBox(height: 18),
          Text(
            'Your listening history, playlists and statistics never leave this '
            'device. There is no account to create and nothing to sync.',
            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          for (final line in const [
            'No analytics or tracking SDKs',
            'Music access is used only for your library',
            'Clear your listening history at any time',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Icon(Icons.check_rounded, size: 18, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(line, style: text.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
