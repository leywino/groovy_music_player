import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../playback/equalizer.dart';

class EqualizerScreen extends ConsumerStatefulWidget {
  const EqualizerScreen({super.key});

  @override
  ConsumerState<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends ConsumerState<EqualizerScreen> {
  @override
  Widget build(BuildContext context) {
    final equalizer = ref.watch(servicesProvider).equalizer;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Equalizer'),
        actions: [
          TextButton(onPressed: equalizer.reset, child: const Text('Reset')),
        ],
      ),
      body: !equalizer.supported
          ? const EmptyState(
              icon: Icons.equalizer_rounded,
              title: 'Not available on iOS',
              message:
                  'iOS does not expose a system audio effect chain for AVPlayer playback. '
                  'Groovy keeps playback untouched rather than showing controls that do nothing.',
            )
          : ValueListenableBuilder<EqualizerState>(
              valueListenable: equalizer.state,
              builder: (context, state, _) {
                if (state.error != null && !state.available) {
                  return EmptyState(
                    icon: Icons.equalizer_rounded,
                    title: 'Equalizer unavailable',
                    message:
                        'This device did not expose an audio session for effects. '
                        'Playback is unaffected.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    8,
                    AppSpacing.page,
                    40,
                  ),
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Enable equalizer', style: text.titleMedium),
                      subtitle: const Text(
                        'Attach real device effects to the current audio session',
                      ),
                      value: state.enabled,
                      onChanged: equalizer.setEnabled,
                    ),
                    const SizedBox(height: 8),
                    Text('PRESETS', style: _overline(scheme, text)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in state.presets)
                          ChoiceChip(
                            label: Text(_prettyPreset(preset.name)),
                            selected: state.selectedPreset == preset.index,
                            onSelected: state.enabled
                                ? (_) => equalizer.applyPreset(preset.index)
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Text('BANDS', style: _overline(scheme, text)),
                    const SizedBox(height: 6),
                    if (!state.enabled)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Turn on the equalizer to adjust bands.',
                          style: text.bodySmall,
                        ),
                      ),
                    for (final band in state.bands)
                      _BandSlider(
                        band: band,
                        level: state.bandLevels[band.index] ?? 0,
                        enabled: state.enabled,
                        onChanged: (value) =>
                            equalizer.setBandLevel(band.index, value),
                      ),
                    if (state.bassBoostAvailable ||
                        state.virtualizerAvailable) ...[
                      const SizedBox(height: 22),
                      Text('ENHANCEMENT', style: _overline(scheme, text)),
                      const SizedBox(height: 6),
                      if (state.bassBoostAvailable)
                        _EnhancementSlider(
                          label: 'Bass boost',
                          value: state.bassBoost,
                          enabled: state.enabled,
                          onChanged: equalizer.setBassBoost,
                        ),
                      if (state.virtualizerAvailable)
                        _EnhancementSlider(
                          label: 'Virtualizer',
                          value: state.virtualizer,
                          enabled: state.enabled,
                          onChanged: equalizer.setVirtualizer,
                        ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      'Effects are provided by the device audio framework. '
                      'Availability and band count vary by hardware.',
                      style: text.bodySmall,
                    ),
                  ],
                );
              },
            ),
    );
  }

  TextStyle? _overline(ColorScheme scheme, TextTheme text) =>
      text.labelSmall?.copyWith(
        letterSpacing: 1.4,
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      );

  static String _prettyPreset(String name) {
    final cleaned = name.replaceAll('_', ' ').toLowerCase();
    if (cleaned.isEmpty) return 'Preset';
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }
}

class _BandSlider extends StatelessWidget {
  const _BandSlider({
    required this.band,
    required this.level,
    required this.enabled,
    required this.onChanged,
  });

  final EqBand band;
  final int level;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final db = (level / 100).toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(
              _frequency(band.centerFrequency),
              style: text.bodySmall,
            ),
          ),
          Expanded(
            child: Slider(
              value: level.clamp(band.minLevel, band.maxLevel).toDouble(),
              min: band.minLevel.toDouble(),
              max: band.maxLevel.toDouble(),
              divisions: ((band.maxLevel - band.minLevel) / 100).round().clamp(
                1,
                40,
              ),
              onChanged: enabled ? (value) => onChanged(value.round()) : null,
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              '${level > 0 ? '+' : ''}$db dB',
              textAlign: TextAlign.end,
              style: text.bodySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _frequency(int hz) {
    if (hz >= 1000) {
      final k = hz / 1000;
      return '${k.toStringAsFixed(k >= 10 ? 0 : 1)} kHz';
    }
    return '$hz Hz';
  }
}

class _EnhancementSlider extends StatelessWidget {
  const _EnhancementSlider({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 94, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.toDouble().clamp(0, 1000),
            max: 1000,
            onChanged: enabled
                ? (v) {
                    onChanged(v.round());
                  }
                : null,
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            '${(value / 10).round()}%',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
