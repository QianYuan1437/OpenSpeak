import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../app_state.dart';
import 'history_page.dart';
import 'home_page.dart';
import 'i18n.dart';
import 'models_page.dart';
import 'refine_page.dart';
import 'scroll_fade.dart';
import 'settings_page.dart';
import 'theme.dart';
import 'window_controls.dart';

/// Responsive navigation: side rail on wide windows, bottom bar on phones.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Page shown first (0 dictation, 1 history, 2 refine, 3 models, 4 settings).
  static int initialPage = 0;
  static bool showRuntime = false;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // Static so the selected page survives the rebuild after pill mode.
  static int _index = HomeShell.initialPage;

  void go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(onOpenModels: () => go(3), onOpenSettings: () => go(4), onOpenRefine: () => go(2)),
      const HistoryPage(),
      const RefinePage(),
      ModelsPage(onOpenRefine: () => go(2)),
      const SettingsPage(),
    ];
    final dests = [
      (Icons.mic_none_rounded, Icons.mic_rounded, t('听写', 'Dictate')),
      (Icons.history_rounded, Icons.history_rounded, t('历史', 'History')),
      (Icons.auto_fix_high_outlined, Icons.auto_fix_high_rounded, t('优化', 'Refine')),
      (Icons.memory_outlined, Icons.memory_rounded, t('模型', 'Models')),
      (Icons.tune_outlined, Icons.tune_rounded, t('设置', 'Settings')),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
    );
    if (!wide) {
      return Scaffold(
        body: SafeArea(child: body),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: go,
          destinations: [
            for (final d in dests) NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
          ],
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final brand = SizedBox(
      height: 64,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset('assets/icon.png', width: 28, height: 28),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              child: Text(
                'OpenSpeak',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: scheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      body: Row(
        children: [
          Container(
            width: MediaQuery.sizeOf(context).width >= 1080 ? 176 : 136,
            color: Theme.of(context).cardTheme.color,
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
            child: Column(
              children: [
                Platform.isWindows ? DragToMoveArea(child: brand) : brand,
                const SizedBox(height: 10),
                Expanded(
                  child: ScrollFade(
                    child: ListView(
                      primary: false,
                      children: [
                        for (final (i, d) in dests.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Material(
                              color: i == _index ? scheme.primary.withValues(alpha: 0.11) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => go(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                                  child: Row(
                                    children: [
                                      Icon(
                                        i == _index ? d.$2 : d.$1,
                                        size: 21,
                                        color: i == _index ? scheme.primary : scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          d.$3,
                                          style: TextStyle(
                                            fontWeight: i == _index ? FontWeight.w700 : FontWeight.w500,
                                            color: i == _index ? scheme.primary : scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: ListenableBuilder(
                    listenable: updater,
                    builder: (context, _) => Tooltip(
                      message: updater.available != null
                          ? t(
                              '发现新版本 v${updater.available!.version}，点击查看',
                              'v${updater.available!.version} is available',
                            )
                          : t('检查更新', 'Check for updates'),
                      child: Material(
                        color: scheme.primary.withValues(alpha: 0.10),
                        shape: StadiumBorder(side: BorderSide(color: scheme.primary.withValues(alpha: 0.28))),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () {
                            SettingsPage.requestUpdateCheck();
                            go(4);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'v${kAppVersion.replaceFirst('-dev.', '.')}',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.primary),
                                ),
                                if (updater.available != null) ...[
                                  const SizedBox(width: 4),
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(color: kListening, shape: BoxShape.circle),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// Common page scaffold: title + scrollable, width-limited content.
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    this.actions = const [],
    required this.children,
    this.maxWidth = 860,
  });

  final String title;
  final double maxWidth;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 720;
    final caption = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
    );
    final inset = narrow ? 16.0 : 24.0;
    final pinned = Platform.isWindows && !narrow;
    final list = ScrollFade(
      child: ListView(
        padding: EdgeInsets.fromLTRB(inset, pinned ? 6 : inset, inset, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!pinned) ...[
                    Row(
                      children: [
                        Expanded(child: caption),
                        ...actions,
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                  for (final c in children) ...[c, const SizedBox(height: 14)],
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (!Platform.isWindows) return list;
    return Column(
      children: [
        SizedBox(
          height: pinned ? 64 : 40,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final left = math.max(inset, (constraints.maxWidth - maxWidth) / 2);
              return Row(
                children: [
                  Expanded(
                    child: DragToMoveArea(
                      child: Container(
                        alignment: Alignment.centerLeft,
                        padding: EdgeInsets.only(left: left),
                        child: pinned ? caption : null,
                      ),
                    ),
                  ),
                  if (pinned && actions.isNotEmpty) ...[...actions, const SizedBox(width: 12)],
                  const Align(alignment: Alignment.topRight, child: WindowControls()),
                ],
              );
            },
          ),
        ),
        Expanded(child: list),
      ],
    );
  }
}
