import '../../app/shell.dart';
import '../../shared/ui.dart';

class Inbox extends ConsumerWidget {
  const Inbox({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t, s = ref.watch(vault);
    final groups = <String, List<Notice>>{};
    for (final n in s.notices) {
      (groups[groupDay(c, n.time)] ??= []).add(n);
    }
    return PageFrame(
      t.notifications,
      trailing: MomentIconButton(
        LucideIcons.checkCheck,
        t.markAll,
        s.unread == 0 ? null : () => s.read(),
        active: true,
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.notices.isEmpty)
            MomentEmptyState(t.noNotifications, icon: LucideIcons.bellOff),
          for (final entry in groups.entries) ...[
            Text(entry.key, style: c.type.titleMedium),
            gap(12),
            for (final n in entry.value)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _Line(n),
              ),
            gap(),
          ],
        ],
      ),
    );
  }
}

class _Line extends ConsumerWidget {
  const _Line(this.n);
  final Notice n;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final s = ref.watch(vault), p = s.people[n.person], t = c.t;
    final text = switch (n.kind) {
      NoticeKind.photo => t.noticePhoto,
      NoticeKind.request => t.noticeInvite,
      NoticeKind.accepted => t.noticeAccepted,
      NoticeKind.reacted => t.noticeReact,
    };
    final shot = n.shot == null ? null : s.find(n.shot!);
    return Material(
      color: n.read ? c.c.surface : c.c.primary.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          s.read(n);
          if (shot != null) {
            c.push('/moments/${shot.id}');
          } else {
            c.go(
              n.kind == NoticeKind.request ? '/friends/requests' : '/friends',
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              MomentAvatar(p, private: !s.friends.contains(p.id), size: 42),
              gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p.name} $text',
                      style: n.read ? c.type.bodyMedium : c.type.titleSmall,
                    ),
                    gap(4),
                    Text(
                      '${stamp(c, n.time)}${n.read ? '' : ' · ${t.unread}'}',
                      style: c.type.bodySmall,
                    ),
                  ],
                ),
              ),
              if (shot != null && c.width >= 460) ...[
                gap(12),
                SizedBox.square(
                  dimension: 52,
                  child: MomentPhotoCard(shot, pixels: 128, radius: 12),
                ),
              ],
              if (!n.read)
                MomentIconButton(
                  LucideIcons.check,
                  t.markRead,
                  () => s.read(n),
                  plain: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
