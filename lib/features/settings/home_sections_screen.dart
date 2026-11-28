import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';

class HomeSectionsScreen extends ConsumerWidget {
  const HomeSectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Home sections')),
      body: ValueListenableBuilder<AppSettings>(
        valueListenable: settings,
        builder: (context, value, _) {
          final sections = value.homeSections;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Text(
                'Drag to reorder. Switch a section off to hide it without '
                'losing your library.',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: sections.length,
                onReorderItem: (oldIndex, newIndex) {
                  final next = [...sections];
                  final moved = next.removeAt(oldIndex);
                  next.insert(newIndex, moved);
                  settings.setHomeSections(next);
                },
                itemBuilder: (context, i) {
                  final section = sections[i];
                  final hidden = value.hiddenHomeSections.contains(section);
                  return ListTile(
                    key: ValueKey(section),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      _icon(section),
                      color: hidden ? scheme.onSurfaceVariant : scheme.primary,
                    ),
                    title: Text(section.label),
                    subtitle: hidden ? const Text('Hidden') : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: !hidden,
                          onChanged: (visible) =>
                              settings.setHomeSectionHidden(section, !visible),
                        ),
                        ReorderableDragStartListener(
                          index: i,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.drag_indicator_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  IconData _icon(HomeSection section) => switch (section) {
    HomeSection.continueListening => Icons.play_circle_outline_rounded,
    HomeSection.recentlyPlayed => Icons.history_rounded,
    HomeSection.recentlyAdded => Icons.new_releases_outlined,
    HomeSection.albums => Icons.album_outlined,
    HomeSection.artists => Icons.people_outline_rounded,
    HomeSection.favorites => Icons.favorite_outline_rounded,
    HomeSection.insights => Icons.insights_rounded,
  };
}
