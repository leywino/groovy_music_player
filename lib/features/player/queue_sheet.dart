import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';

Future<void> showQueueSheet(BuildContext context, WidgetRef ref) {
  return showGroovySheet(context, builder: (_) => const _QueueSheet());
}

class _QueueSheet extends ConsumerStatefulWidget {
  const _QueueSheet();

  @override
  ConsumerState<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<_QueueSheet> {
  @override
  Widget build(BuildContext context) {
    final service = ref.watch(playbackProvider);
    return AnimatedBuilder(
      animation: service.snapshot,
      builder: (context, _) {
        final queue = service.queue;
        final index = service.index;
        final scheme = Theme.of(context).colorScheme;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeading(
              title: 'Queue',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: queue.isEmpty
                        ? null
                        : () => _saveQueue(context, ref, queue),
                    child: const Text('Save'),
                  ),
                  IconButton(
                    tooltip: 'Clear queue',
                    onPressed: queue.isEmpty
                        ? null
                        : () async {
                            await service.clearQueue();
                            if (context.mounted) Navigator.pop(context);
                          },
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
                ],
              ),
            ),
            if (queue.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Text('The queue is empty'),
              )
            else
              Flexible(
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: queue.length,
                  onReorderItem: (oldIndex, newIndex) {
                    service.moveQueueItem(oldIndex, newIndex);
                  },
                  itemBuilder: (context, i) {
                    final track = queue[i];
                    final isCurrent = i == index;
                    return Dismissible(
                      key: ValueKey('${track.id}-$i'),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => service.removeFromQueue(i),
                      background: Container(
                        color: scheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: Icon(
                          Icons.remove_circle_outline_rounded,
                          color: scheme.onErrorContainer,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          onTap: () => service.seekToIndex(i),
                          leading: ArtworkView(
                            artworkKey: track.artworkKey,
                            size: 42,
                            radius: 9,
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: isCurrent ? scheme.primary : null,
                                ),
                          ),
                          subtitle: Text(
                            track.displayArtist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isCurrent)
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 18,
                                  color: scheme.primary,
                                ),
                              IconButton(
                                tooltip: 'Remove',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => service.removeFromQueue(i),
                              ),
                              ReorderableDragStartListener(
                                index: i,
                                child: const Padding(
                                  padding: EdgeInsets.only(left: 2, right: 8),
                                  child: Icon(
                                    Icons.drag_handle_rounded,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          contentPadding: const EdgeInsets.only(
                            left: 20,
                            right: 8,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            if (queue.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                child: Row(
                  children: [
                    Icon(
                      Icons.queue_music_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${queue.length} tracks · ${_total(queue)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _total(List<Track> queue) {
    final total = queue.fold<Duration>(
      Duration.zero,
      (sum, track) => sum + track.duration,
    );
    final hours = total.inHours;
    final minutes = total.inMinutes % 60;
    return hours > 0 ? '$hours hr $minutes min' : '$minutes min';
  }

  Future<void> _saveQueue(
    BuildContext context,
    WidgetRef ref,
    List<Track> queue,
  ) async {
    final controller = TextEditingController(text: 'Current queue');
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save queue as playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Playlist name'),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    final services = ref.read(servicesProvider);
    final id = await services.playlists.create(name: name.trim());
    await services.playlists.addTracks(id, queue.map((t) => t.id).toList());
    if (context.mounted) {
      showGroovySnackBar(context, 'Queue saved to playlist');
      Navigator.pop(context);
    }
  }
}
