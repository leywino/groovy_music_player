import 'package:material_ui/material_ui.dart';

import 'mini_player.dart';

/// Scaffold with the global mini player pinned above the bottom inset.
///
/// Used by pushed screens that should preserve playback context. Screens that
/// own the full-screen experience (Now Playing, lyrics, equalizer, settings)
/// keep a plain [Scaffold] instead.
class PlayerScaffold extends StatelessWidget {
  const PlayerScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.showMiniPlayer = true,
    this.resizeToAvoidBottomInset,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final bool showMiniPlayer;
  final bool? resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: body,
      floatingActionButton: floatingActionButton,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: showMiniPlayer ? const MiniPlayerBar() : null,
    );
  }
}
