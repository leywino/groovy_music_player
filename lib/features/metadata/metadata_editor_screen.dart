import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../data/metadata_writer.dart';
import '../../domain/models.dart';

class MetadataEditorScreen extends ConsumerStatefulWidget {
  const MetadataEditorScreen({super.key, required this.track});
  final Track track;

  @override
  ConsumerState<MetadataEditorScreen> createState() =>
      _MetadataEditorScreenState();
}

class _MetadataEditorScreenState extends ConsumerState<MetadataEditorScreen> {
  late final Map<String, TextEditingController> _controllers = {
    'title': TextEditingController(text: widget.track.title),
    'artist': TextEditingController(text: widget.track.artist),
    'album': TextEditingController(text: widget.track.album),
    'albumArtist': TextEditingController(text: widget.track.albumArtist),
    'genre': TextEditingController(text: widget.track.genre),
    'year': TextEditingController(
      text: widget.track.year == 0 ? '' : '${widget.track.year}',
    ),
    'track': TextEditingController(
      text: widget.track.trackNumber == 0 ? '' : '${widget.track.trackNumber}',
    ),
    'disc': TextEditingController(
      text: widget.track.discNumber == 0 ? '' : '${widget.track.discNumber}',
    ),
  };
  Uint8List? _artworkBytes;
  bool _saving = false;

  bool get _writable => widget.track.filePath.isNotEmpty;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickArtwork() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final bytes = await files.first.readAsBytes();
    if (mounted) setState(() => _artworkBytes = bytes);
  }

  Future<void> _save() async {
    if (!_writable) {
      showGroovySnackBar(
        context,
        'This file is not writable. Import the file into Groovy to edit tags.',
      );
      return;
    }
    final title = _controllers['title']!.text.trim();
    if (title.isEmpty) {
      showGroovySnackBar(context, 'A title is required.');
      return;
    }
    setState(() => _saving = true);
    final draft = MetadataDraft(
      title: title,
      artist: _controllers['artist']!.text,
      album: _controllers['album']!.text,
      albumArtist: _controllers['albumArtist']!.text,
      genre: _controllers['genre']!.text,
      year: int.tryParse(_controllers['year']!.text.trim()),
      trackNumber: int.tryParse(_controllers['track']!.text.trim()),
      discNumber: int.tryParse(_controllers['disc']!.text.trim()),
      artworkBytes: _artworkBytes,
    );
    final services = ref.read(servicesProvider);
    final result = await services.metadata.write(widget.track, draft);
    setState(() => _saving = false);
    if (!mounted) return;
    if (result.ok) {
      await services.scan.run(full: false);
      if (!mounted) return;
      showGroovySnackBar(context, 'Tags saved');
      Navigator.pop(context);
    } else {
      showGroovySnackBar(context, result.message ?? 'Could not save tags');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit tags'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          8,
          AppSpacing.page,
          48,
        ),
        children: [
          if (!_writable)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Tag writing is unavailable for this file. Files indexed through '
                'Android MediaStore can be read-only; files imported into Groovy are editable.',
                style: text.bodySmall,
              ),
            ),
          Center(
            child: Column(
              children: [
                ArtworkView(
                  artworkKey: _artworkBytes == null
                      ? widget.track.artworkKey
                      : null,
                  size: 150,
                  radius: 18,
                ),
                if (_artworkBytes != null) ...[
                  const SizedBox(height: 8),
                  Text('New artwork selected', style: text.bodySmall),
                ],
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: _pickArtwork,
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: const Text('Change artwork'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _field(
            'title',
            'Title',
            textCapitalization: TextCapitalization.words,
          ),
          _field(
            'artist',
            'Artist',
            textCapitalization: TextCapitalization.words,
          ),
          _field(
            'album',
            'Album',
            textCapitalization: TextCapitalization.words,
          ),
          _field(
            'albumArtist',
            'Album artist',
            textCapitalization: TextCapitalization.words,
          ),
          _field(
            'genre',
            'Genre',
            textCapitalization: TextCapitalization.words,
          ),
          Row(
            children: [
              Expanded(
                child: _field(
                  'year',
                  'Year',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _field(
                  'track',
                  'Track',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _field(
                  'disc',
                  'Disc',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Tags are written atomically with a verified backup. If writing '
            'fails, the original file is restored untouched.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _field(
    String key,
    String label, {
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: _controllers[key],
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
