import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/groovy_interaction.dart';
import '../home/home_screen.dart';
import '../insights/insights_screen.dart';
import '../library/library_screen.dart';
import '../player/mini_player.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _tab = 0;

  static const _settingsIndex = 4;
  static const _tabs = [
    _TabItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _TabItem(
      Icons.library_music_outlined,
      Icons.library_music_rounded,
      'Library',
    ),
    _TabItem(Icons.search_outlined, Icons.search_rounded, 'Search'),
    _TabItem(Icons.insights_outlined, Icons.insights_rounded, 'Insights'),
    _TabItem(Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeInitialScan());
  }

  Future<void> _maybeInitialScan() async {
    final services = ref.read(servicesProvider);
    if (!await services.hasAudioPermission()) return;
    final count = await services.library.stats();
    if (count.trackCount == 0) {
      await services.scan.run(full: true);
    } else {
      // Incremental refresh in the background on launch.
      await services.scan.run(full: false);
    }
  }

  void _select(int index) {
    if (index == _tab) return;
    GroovyHaptics.tap();
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: IndexedStack(
        index: _tab,
        children: const [
          HomeScreen(),
          LibraryScreen(),
          SearchScreen(),
          InsightsScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
              width: 0.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_tab != _settingsIndex) const MiniPlayer(),
                SizedBox(
                  height: 62,
                  child: Row(
                    children: [
                      for (var i = 0; i < _tabs.length; i++)
                        Expanded(
                          child: FocusTraversalOrder(
                            order: NumericFocusOrder(i.toDouble()),
                            child: _NavItem(
                              item: _tabs[i],
                              selected: _tab == i,
                              onTap: () => _select(i),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  const _TabItem(this.icon, this.activeIcon, this.label);
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _TabItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      label: '${item.label} tab',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: AppMotion.scale(context, AppMotion.fast),
              curve: AppMotion.curve,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              decoration: BoxDecoration(
                color: selected
                    ? scheme.primary.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: AnimatedSwitcher(
                duration: AppMotion.fast,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween(begin: 0.82, end: 1.0).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  key: ValueKey(selected),
                  size: 23,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
