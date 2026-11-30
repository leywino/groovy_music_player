import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/groovy_interaction.dart';
import '../../core/widgets/name_dialog.dart';
import '../../domain/models.dart';
import '../../playback/playback_service.dart';
import 'saved_queues_sheet.dart';

Future<void> showQueueSheet(BuildContext context, WidgetRef ref) {
  return showGroovySheet(context, builder: (_) => const _QueueSheet());
}

class _QueueSheet extends ConsumerStatefulWidget {
  const _QueueSheet();

  @override
  ConsumerState<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<_QueueSheet> {
  final _scroll = ScrollController();
  bool _didScroll = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _revealCurrent(int index) {
    // Leave short queues at the top; scrolling three rows in makes the sheet
    // open mid-list and clip the first row.
    if (_didScroll || index < 4) return;
    _didScroll = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = (index * 62.0).clamp(
        0.0,
        _scroll.position.maxScrollExtent,
      );
      _scroll.jumpTo(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(playbackProvider);
    return AnimatedBuilder(
      animation: service.snapshot,
      builder: (context, _) {
        final queue = service.queue;
        final index = service.index;
        final scheme = Theme.of(context).colorScheme;
        _revealCurrent(index);
        return FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetHeading(
                title: 'Queue',
                trailing: FocusTraversalGroup(
                  policy: OrderedTraversalPolicy(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FocusTraversalOrder(
                        order: NumericFocusOrder(0),
                        child: IconButton(
                          tooltip: 'Saved queues',
                          onPressed: () => showSavedQueuesSheet(context, ref),
                          icon: const Icon(Icons.bookmarks_outlined),
                        ),
                      ),
                      FocusTraversalOrder(
                        order: NumericFocusOrder(1),
                        child: TextButton(
                          onPressed: queue.isEmpty
                              ? null
                              : () => _saveQueue(context, ref, queue),
                          child: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (queue.isEmpty)
                FocusTraversalOrder(
                  order: NumericFocusOrder(1),
                  child: const Padding(
                    padding: EdgeInsets.only(bottom: 28),
                    child: EmptyState(
                      icon: Icons.queue_music_rounded,
                      title: 'Queue is empty',
                      message: 'Play an album, artist or playlist to build a queue here.',
                    ),
                  ),
                )
              else ...[
                FocusTraversalOrder(
                  order: NumericFocusOrder(1),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                    child: Row(
                      children: [
                        Text(
                          '${plural(queue.length, 'track')} · ${_total(queue)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const Spacer(),
                        FocusTraversalOrder(
                          order: NumericFocusOrder(0),
                          child: TextButton.icon(
                            onPressed: () => _confirmClear(context, service),
                            icon: const Icon(
                              Icons.delete_sweep_outlined,
                              size: 17,
                            ),
                            label: const Text('Clear'),
                            style: TextButton.styleFrom(
                              foregroundColor: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Flexible(
                  child: FocusTraversalGroup(
                    policy: OrderedTraversalPolicy(),
                    child: ReorderableListView.builder(
                      scrollController: _scroll,
                      shrinkWrap: true,
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: queue.length,
                      onReorderItem: (oldIndex, newIndex) {
                        GroovyHaptics.tap();
                        service.moveQueueItem(oldIndex, newIndex);
                      },
                      itemBuilder: (context, i) {
                        final track = queue[i];
                        return Dismissible(
                          key: ValueKey('${track.id}-$i'),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => service.removeFromQueue(i),
                          background: Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.errorContainer,
                              borderRadius: BorderRadius.circular(AppRadii.lg),
                            ),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 24),
                            child: Icon(
                              Icons.remove_circle_outline_rounded,
                              color: scheme.onErrorContainer,
                            ),
                          ),
                          child: FocusTraversalOrder(
                            order: NumericFocusOrder(i.toDouble()),
                            child: _QueueRow(
                              track: track,
                              isCurrent: i == index,
                              onTap: () => service.seekToIndex(i),
                              onRemove: () => service.removeFromQueue(i),
                              index: i,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ],
          ),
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

  Future<void> _confirmClear(
    BuildContext context,
    PlaybackService service,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear the queue?'),
        content: const Text(
          'Playback stops and the queue is emptied. Your library and '
          'playlists are untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await service.clearQueue();
      if (context.mounted) Navigator.pop(context);
    }
  }

  Future<void> _saveQueue(
    BuildContext context,
    WidgetRef ref,
    List<Track> queue,
  ) async {
    final name = await showNameDialog(
      context,
      title: 'Save queue as playlist',
      label: 'Playlist name',
      initialValue: 'Current queue',
    );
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

class _QueueRow extends StatelessWidget {
  const _QueueRow({
    required this.track,
    required this.isCurrent,
    required this.onTap,
    required this.onRemove,
    required this.index,
  });

  final Track track;
  final bool isCurrent;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: AnimatedContainer(
        duration: AppMotion.scale(context, AppMotion.fast),
        curve: AppMotion.curve,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        decoration: BoxDecoration(
          color: isCurrent
              ? scheme.primary.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 2, 6),
              child: Row(
                children: [
                  FocusTraversalOrder(
                    order: NumericFocusOrder(0),
                    child: ArtworkView(
                      artworkKey: track.artworkKey,
                      size: 44,
                      radius: 10,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FocusTraversalOrder(
                      order: NumericFocusOrder(1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(
                              color: isCurrent
                                  ? scheme.primary
                                  : scheme.onSurface,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.displayArtist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isCurrent)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: PlayingIndicator(trackId: track.id, size: 18),
                    ),
                  FocusTraversalOrder(
                    order: NumericFocusOrder(2),
                    child: IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onRemove,
                    ),
                  ),
                  FocusTraversalOrder(
                    order: NumericFocusOrder(3),
                    child: ReorderableDragStartListener(
                      index: index,
                      child: Semantics(
                        label: 'Reorder ${track.title}',
                        child: const Padding(
                          padding: EdgeInsets.only(left: 2, right: 10),
                          child: Icon(Icons.drag_handle_rounded, size: 20),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
