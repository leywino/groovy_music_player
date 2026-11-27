import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/widgets/common.dart';

Future<void> showAddToPlaylist(
  BuildContext context,
  WidgetRef ref,
  List<int> trackIds,
) {
  return showGroovySheet(
    context,
    builder: (_) => _AddToPlaylistSheet(trackIds: trackIds),
  );
}

class _AddToPlaylistSheet extends ConsumerWidget {
  const _AddToPlaylistSheet({required this.trackIds});
  final List<int> trackIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetHeading(title: 'Add to playlist'),
        ListTile(
          leading: const Icon(Icons.add_rounded),
          title: const Text('New playlist'),
          onTap: () async {
            final controller = TextEditingController();
            final name = await showDialog<String>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('New playlist'),
                content: TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Name'),
                  onSubmitted: (v) => Navigator.pop(context, v),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, controller.text),
                    child: const Text('Create'),
                  ),
                ],
              ),
            );
            controller.dispose();
            if (name == null || name.trim().isEmpty) return;
            final repo = ref.read(playlistRepositoryProvider);
            final id = await repo.create(name: name.trim());
            await repo.addTracks(id, trackIds);
            if (context.mounted) {
              Navigator.pop(context);
              showGroovySnackBar(context, 'Added to ${name.trim()}');
            }
          },
        ),
        const Divider(),
        Flexible(
          child: playlists.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load playlists: $e'),
            ),
            data: (items) => items.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('No playlists yet'),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final playlist = items[i];
                      return ListTile(
                        leading: const Icon(Icons.queue_music_rounded),
                        title: Text(playlist.name),
                        subtitle: Text('${playlist.trackCount} tracks'),
                        onTap: () async {
                          await ref
                              .read(playlistRepositoryProvider)
                              .addTracks(playlist.id, trackIds);
                          if (context.mounted) {
                            Navigator.pop(context);
                            showGroovySnackBar(
                              context,
                              'Added to ${playlist.name}',
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
