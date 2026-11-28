import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/artwork_view.dart';

class ThemeScreen extends ConsumerWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final value = settings.value;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Theme & personalization')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
        children: [
          Text('THEME', style: _label(scheme, text)),
          const SizedBox(height: 10),
          SegmentedButton<ThemePreference>(
            segments: const [
              ButtonSegment(
                value: ThemePreference.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto_rounded, size: 18),
              ),
              ButtonSegment(
                value: ThemePreference.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode_outlined, size: 18),
              ),
              ButtonSegment(
                value: ThemePreference.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode_outlined, size: 18),
              ),
            ],
            selected: {value.theme},
            onSelectionChanged: (selection) =>
                settings.setTheme(selection.first),
          ),
          const SizedBox(height: 26),
          Text('ACCENT', style: _label(scheme, text)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (var i = 0; i < accents.length; i++)
                GestureDetector(
                  onTap: () => settings.setAccent(i),
                  child: AnimatedContainer(
                    duration: AppMotion.fast,
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: accents[i].color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: value.accentIndex == i
                            ? scheme.onSurface
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: value.accentIndex == i
                        ? Icon(
                            Icons.check_rounded,
                            color: accents[i].color.computeLuminance() > 0.55
                                ? Colors.black
                                : Colors.white,
                            size: 20,
                          )
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 30),
          Text('ARTWORK', style: _label(scheme, text)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final style in ArtworkStyle.values)
                Expanded(
                  child: GestureDetector(
                    onTap: () => settings.setArtworkStyle(style),
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: value.artworkStyle == style
                            ? scheme.primary.withValues(alpha: 0.12)
                            : scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: value.artworkStyle == style
                              ? scheme.primary
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        children: [
                          ArtworkView(
                            artworkKey: null,
                            size: 72,
                            artworkStyle: style,
                            radius: switch (style) {
                              ArtworkStyle.circle => 36,
                              ArtworkStyle.square => 3,
                              ArtworkStyle.rounded => 14,
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(switch (style) {
                            ArtworkStyle.rounded => 'Rounded',
                            ArtworkStyle.circle => 'Circular',
                            ArtworkStyle.square => 'Square',
                          }, style: text.labelSmall),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 30),
          Text('EXPERIENCE', style: _label(scheme, text)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reduce motion'),
            subtitle: const Text(
              'Limit large transitions and animated artwork',
            ),
            value: value.reduceMotion,
            onChanged: settings.setReduceMotion,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Recently added on Home'),
            value: value.showRecentlyAdded,
            onChanged: settings.setShowRecentlyAdded,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Listening insights on Home'),
            value: value.showInsights,
            onChanged: settings.setShowInsights,
          ),
          const SizedBox(height: 24),
          Text(
            'Artwork colors adapt the Now Playing backdrop. Contrast is checked '
            'so text stays readable on every image.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }

  TextStyle? _label(ColorScheme scheme, TextTheme text) =>
      text.labelSmall?.copyWith(
        letterSpacing: 1.4,
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      );
}
