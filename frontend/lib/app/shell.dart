import '../shared/ui.dart';

typedef Nav = ({String path, String label, IconData icon});
List<Nav> destinations(BuildContext c) => [
  (path: '/camera', label: c.t.camera, icon: LucideIcons.camera),
  (path: '/moments', label: c.t.moments, icon: LucideIcons.layers),
  (path: '/history', label: c.t.history, icon: LucideIcons.history),
  (path: '/friends', label: c.t.friends, icon: LucideIcons.usersRound),
  (path: '/notifications', label: c.t.notifications, icon: LucideIcons.bell),
  (path: '/profile', label: c.t.profile, icon: LucideIcons.userRound),
  (path: '/settings', label: c.t.settings, icon: LucideIcons.settings),
];
void goSection(BuildContext c, String path) async {
  if (GoRouterState.of(c).uri.path == path) return;
  final store = ProviderScope.containerOf(c).read(vault);
  if (store.source != null &&
      ['/editor', '/send'].contains(GoRouterState.of(c).uri.path)) {
    if (!await confirm(c, c.t.discard, c.t.discardHint) || !c.mounted) return;
    store.discard();
  }
  if (c.mounted) c.go(path);
}

class Shell extends StatelessWidget {
  const Shell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  @override
  Widget build(BuildContext c) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: Row(
            children: [
              if (!c.compact) MomentSidebar(path),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: c.compact && !['/editor', '/send'].contains(path)
        ? MomentNavigationBar(path)
        : null,
  );
}

class NavItem extends ConsumerWidget {
  const NavItem(
    this.item,
    this.path, {
    super.key,
    this.labels = false,
    this.mobile = false,
  });
  final Nav item;
  final String path;
  final bool labels, mobile;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final active =
        path.startsWith(item.path) ||
        (item.path == '/camera' && ['/editor', '/send'].contains(path));
    final count = ref.watch(
      vault.select(
        (s) => s.badges
            ? switch (item.path) {
                '/notifications' => s.unread,
                '/friends' => s.incoming.length,
                _ => 0,
              }
            : 0,
      ),
    );
    final color = active ? c.c.primary : c.c.onSurfaceVariant;
    return Semantics(
      selected: active,
      button: true,
      label: item.label,
      onTap: () => goSection(c, item.path),
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: AnimatedContainer(
          duration: c.motion(),
          decoration: BoxDecoration(
            color: active
                ? c.c.primary.withValues(alpha: .14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => goSection(c, item.path),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: labels ? 16 : 0,
                  vertical: mobile ? 12 : 14,
                ),
                child: Row(
                  mainAxisAlignment: labels
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    MomentBadge(
                      Icon(item.icon, color: color, size: mobile ? 23 : 22),
                      labels ? 0 : count,
                    ),
                    if (labels) ...[
                      gap(14),
                      Expanded(
                        child: Text(
                          item.label,
                          style: c.type.titleSmall!.copyWith(
                            color: active ? color : c.c.onSurface,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (count > 0)
                        MomentBadge(
                          const SizedBox(width: 12, height: 10),
                          count,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MomentSidebar extends ConsumerWidget {
  const MomentSidebar(this.path, {super.key});
  final String path;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final labels = c.width >= 1024 && MediaQuery.textScalerOf(c).scale(14) < 20;
    final items = destinations(c);
    final me = ref.watch(vault).me;
    return Container(
      width: labels ? (c.width >= 1440 ? 254 : 226) : 86,
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: c.c.outlineVariant)),
      ),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              labels ? 18 : 13,
              32,
              labels ? 18 : 13,
              20,
            ),
            sliver: SliverList.list(
              children: [
                Align(
                  alignment: labels ? Alignment.centerLeft : Alignment.center,
                  child: Padding(
                    padding: EdgeInsets.only(left: labels ? 12 : 0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: MomentLogo(size: 38, word: labels),
                    ),
                  ),
                ),
                gap(40),
                for (final item in items.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: NavItem(item, path, labels: labels),
                  ),
              ],
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  NavItem(items.last, path, labels: labels),
                  gap(14),
                  const Divider(),
                  gap(14),
                  InkWell(
                    onTap: () => goSection(c, '/profile'),
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          MomentAvatar(me, size: 40),
                          if (labels) ...[
                            gap(10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    me.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: c.type.titleSmall,
                                  ),
                                  Text(
                                    '@${me.handle}',
                                    style: c.type.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              LucideIcons.chevronsUpDown,
                              color: c.c.onSurfaceVariant,
                              size: 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  gap(10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MomentNavigationBar extends StatelessWidget {
  const MomentNavigationBar(this.path, {super.key});
  final String path;
  @override
  Widget build(BuildContext c) {
    final items = destinations(c);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.c.surface,
        border: Border(top: BorderSide(color: c.c.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              for (final i in [1, 2, 0, 3, 5])
                Expanded(child: NavItem(items[i], path, mobile: true)),
            ],
          ),
        ),
      ),
    );
  }
}

class PageFrame extends StatelessWidget {
  const PageFrame(
    this.title,
    this.child, {
    super.key,
    this.max = 800,
    this.trailing,
    this.back,
    this.scroll = true,
  });
  final Widget child;
  final String title;
  final Widget? trailing;
  final VoidCallback? back;
  final double max;
  final bool scroll;
  @override
  Widget build(BuildContext c) {
    final inset = c.width < 360
        ? 14.0
        : c.compact
        ? 20.0
        : 32.0;
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          gap(c.compact ? 18 : 32),
          Row(
            children: [
              if (back != null) ...[
                MomentIconButton(LucideIcons.arrowLeft, c.t.back, back),
                gap(10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: c.compact
                      ? c.type.headlineSmall
                      : c.type.headlineLarge,
                ),
              ),
              if (trailing != null) ...[gap(6), trailing!],
            ],
          ),
          gap(c.compact ? 18 : 26),
          if (scroll) ...[child, gap(32)] else Expanded(child: child),
        ],
      ),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: scroll
            ? SingleChildScrollView(primary: false, child: content)
            : content,
      ),
    );
  }
}
