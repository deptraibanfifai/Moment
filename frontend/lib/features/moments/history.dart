import '../../app/shell.dart';
import '../../shared/ui.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t, s = ref.watch(vault);
    final params = GoRouterState.of(c).uri.queryParameters;
    final selected = int.tryParse(params['friend'] ?? '');
    final friend = s.friends.contains(selected) ? selected : null;
    final mode = ['sent', 'received'].contains(params['mode'])
        ? params['mode']
        : null;
    void filter(String? value, int? id) => c.go(
      Uri(
        path: '/history',
        queryParameters: {'mode': ?value, if (id != null) 'friend': '$id'},
      ).toString(),
    );
    final groups = <String, List<Shot>>{};
    for (final item in s.shots) {
      if (mode == 'sent' && !item.own || mode == 'received' && item.own) {
        continue;
      }
      if (friend != null &&
          item.author != friend &&
          !(item.own && item.recipients.contains(friend))) {
        continue;
      }
      (groups[groupDay(c, item.time)] ??= []).add(item);
    }
    final filters = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final e in <String?, String>{
            null: t.all,
            'sent': t.sent,
            'received': t.received,
          }.entries) ...[
            MomentChip(
              e.value,
              selected: e.key == mode,
              tap: () => filter(e.key, friend),
            ),
            gap(8),
          ],
          if (friend != null)
            MomentChip(
              s.people[friend].name,
              selected: true,
              icon: LucideIcons.x,
              tap: () => filter(mode, null),
            ),
        ],
      ),
    );
    return PageFrame(
      t.history,
      max: 1160,
      scroll: false,
      trailing: MomentIconButton(
        LucideIcons.slidersHorizontal,
        t.filter,
        () async {
          final id = await sheet<int>(
            c,
            Column(
              children: [
                ListTile(title: Text(t.all), onTap: () => Navigator.pop(c, -1)),
                for (final i in s.friends)
                  ListTile(
                    leading: MomentAvatar(s.people[i], size: 36),
                    title: Text(s.people[i].name),
                    selected: i == friend,
                    onTap: () => Navigator.pop(c, i),
                  ),
              ],
            ),
          );
          if (id != null && c.mounted) filter(mode, id < 0 ? null : id);
        },
        active: friend != null,
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          filters,
          gap(18),
          Expanded(
            child: LayoutBuilder(
              builder: (c, b) {
                final count = (b.maxWidth / (c.compact ? 130 : 204))
                    .floor()
                    .clamp(2, 5);
                return CustomScrollView(
                  key: ValueKey((mode, friend)),
                  slivers: [
                    if (groups.isEmpty)
                      SliverToBoxAdapter(
                        child: MomentEmptyState(t.emptyPhotos),
                      ),
                    for (final entry in groups.entries) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14, top: 8),
                          child: Text(entry.key, style: c.type.titleMedium),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: 22),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: count,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                              ),
                          itemCount: entry.value.length,
                          itemBuilder: (c, i) {
                            final shot = entry.value[i];
                            return MomentPhotoCard(
                              shot,
                              tap: () => c.push('/moments/${shot.id}'),
                              overlay: Align(
                                alignment: Alignment.bottomLeft,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: MomentAvatar(
                                    s.people[shot.author],
                                    size: 30,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
