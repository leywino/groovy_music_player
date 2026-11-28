import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/name_dialog.dart';
import '../../core/widgets/common.dart';
import '../../domain/queue_session.dart';

Future<void> showSavedQueuesSheet(BuildContext context, WidgetRef ref) {
  return showGroovySheet(context, builder: (_) => const _SavedQueuesSheet());
}

class _SavedQueuesSheet extends ConsumerWidget {
  const _SavedQueuesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.read(servicesProvider);
    return StreamBuilder<List<SavedQueueSession>>(
      stream: services.queueSessions.watch(),
      builder: (context, snapshot) {
        final sessions = snapshot.data ?? const <SavedQueueSession>[];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeading(
              title: 'Saved queues',
              trailing: TextButton(
                onPressed: services.playback.queue.isEmpty
                    ? null
                    : () => _saveCurrent(context, ref),
                child: const Text('Save current'),
              ),
            ),
            if (sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
                child: EmptyState(
                  icon: Icons.bookmark_border_rounded,
                  title: 'No saved queues',
                  message:
                      'Save the current queue to return to it later, even '
                      'after the library changes.',
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: sessions.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, i) {
                    final session = sessions[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.only(left: 20, right: 8),
                      leading: Icon(
                        Icons.bookmark_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        session.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${plural(session.paths.length, 'track')} · '
                        '${relativeDate(session.savedAt)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Restore queue',
                            icon: const Icon(Icons.play_arrow_rounded),
                            onPressed: () => _restore(context, ref, session),
                          ),
                          IconButton(
                            tooltip: 'Delete saved queue',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => _delete(context, ref, session),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _saveCurrent(BuildContext context, WidgetRef ref) async {
    final services = ref.read(servicesProvider);
    final playback = services.playback;
    if (playback.queue.isEmpty) return;
    final name = await showNameDialog(
      context,
      title: 'Save queue',
      label: 'Name',
      initialValue: 'Queue · ${playback.queue.length} tracks',
    );
    if (name == null || name.trim().isEmpty) return;
    await services.queueSessions.save(
      name: name,
      tracks: playback.queue,
      index: playback.index,
      positionMs: playback.snapshot.value.position.inMilliseconds,
    );
    if (context.mounted) showGroovySnackBar(context, 'Queue saved');
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    SavedQueueSession session,
  ) async {
    final services = ref.read(servicesProvider);
    final resolved = await services.queueSessions.resolve(session);
    if (!context.mounted) return;
    if (resolved.tracks.isEmpty) {
      showGroovySnackBar(context, 'No tracks from this queue are available');
      return;
    }
    await services.playback.setQueue(
      resolved.tracks,
      startIndex: resolved.index,
      initialPosition: Duration(milliseconds: resolved.positionMs),
      autoPlay: false,
    );
    if (!context.mounted) return;
    Navigator.pop(context);
    showGroovySnackBar(context, 'Queue restored');
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    SavedQueueSession session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete saved queue?'),
        content: Text(
          '“${session.name}” will be removed. Your music files and playlists '
          'are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(servicesProvider).queueSessions.delete(session.id);
  }
}
