import '../../app/shell.dart';
import '../../demo/fixtures.dart';
import '../../shared/ui.dart';

enum FriendTab {
  friends('/friends'),
  add('/friends/add'),
  requests('/friends/requests');

  const FriendTab(this.path);
  final String path;
}

class FriendsPage extends ConsumerStatefulWidget {
  const FriendsPage(this.tab, {super.key});
  final FriendTab tab;
  @override
  ConsumerState<FriendsPage> createState() => _ListPage();
}

class _ListPage extends ConsumerState<FriendsPage> {
  final controller = TextEditingController();
  String query = '';
  bool incoming = true;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final t = c.t, s = ref.watch(vault), tab = widget.tab;
    final isList = tab == FriendTab.friends, add = tab == FriendTab.add;
    final title = switch (tab) {
      FriendTab.friends => t.friends,
      FriendTab.requests => t.requests,
      FriendTab.add => t.addFriend,
    };
    final person = s.search(query);
    final ids = isList
        ? s.friends
              .where(
                (i) => '${s.people[i].name} ${s.people[i].handle}'
                    .toLowerCase()
                    .contains(query),
              )
              .toList()
        : add
        ? [if (person != null) person.id]
        : (incoming ? s.incoming : s.outgoing).toList();
    return PageFrame(
      title,
      max: 820,
      back: isList ? null : () => c.go('/friends'),
      trailing: isList
          ? MomentIconButton(
              LucideIcons.userPlus,
              t.addFriend,
              () => c.go('/friends/add'),
              active: true,
            )
          : null,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isList) ...[
            MomentCard(
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: MomentBadge(
                  const Icon(LucideIcons.mailOpen),
                  s.incoming.length,
                ),
                title: Text(t.requests, style: c.type.titleMedium),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => c.go('/friends/requests'),
              ),
              padding: 12,
            ),
            gap(18),
          ],
          if (isList || add)
            MomentSearchBar(
              (q) => setState(() => query = q.trim().toLowerCase()),
              controller: controller,
              exact: add,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                MomentChip(
                  '${t.received} · ${s.incoming.length}',
                  selected: incoming,
                  tap: () => setState(() => incoming = true),
                ),
                MomentChip(
                  '${t.sent} · ${s.outgoing.length}',
                  selected: !incoming,
                  tap: () => setState(() => incoming = false),
                ),
              ],
            ),
          gap(20),
          if (isList) ...[
            Text(t.friendCount(s.friends.length), style: c.type.titleMedium),
            gap(),
          ],
          if (add && query.isEmpty) ...[
            Text(t.examples, style: c.type.bodySmall),
            gap(8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final handle in examples)
                  if (s.search(handle) != null)
                    MomentChip(
                      '@$handle',
                      tap: () {
                        controller.text = handle;
                        setState(() => query = handle);
                      },
                    ),
              ],
            ),
          ] else if (ids.isEmpty)
            MomentEmptyState(
              isList && s.friends.isEmpty
                  ? t.noFriends
                  : tab == FriendTab.requests
                  ? t.noRequests
                  : t.noResults,
              icon: LucideIcons.usersRound,
            )
          else
            MomentCard(
              Column(children: [for (final i in ids) _FriendRow(s.people[i])]),
              padding: 12,
            ),
        ],
      ),
    );
  }
}

class _FriendRow extends ConsumerWidget {
  const _FriendRow(this.p);
  final Person p;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final s = ref.watch(vault), t = c.t, id = p.id;
    final friend = s.friends.contains(id);
    Future<void> menu() async {
      final block = await sheet<bool>(
        c,
        Column(
          children: [
            ListTile(
              leading: const Icon(LucideIcons.userMinus),
              title: Text(t.remove),
              onTap: () => Navigator.pop(c, false),
            ),
            ListTile(
              leading: Icon(LucideIcons.ban, color: c.c.error),
              title: Text(t.block),
              onTap: () => Navigator.pop(c, true),
            ),
          ],
        ),
      );
      if (block == null || !c.mounted) return;
      final title = block ? t.block : t.remove;
      if (await confirm(
        c,
        '$title · ${p.name}',
        block ? t.blockHint : t.removeHint,
        action: title,
      )) {
        s.remove(id, block: block);
      }
    }

    final person = Row(
      children: [
        MomentAvatar(p, private: !friend),
        gap(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, style: c.type.titleMedium),
              Text(
                '@${p.handle}',
                style: c.type.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
    final action = friend
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (GoRouterState.of(c).uri.path == '/friends/add')
                Flexible(child: Text(t.already, style: c.type.bodySmall)),
              MomentIconButton(LucideIcons.ellipsis, t.more, menu, plain: true),
            ],
          )
        : s.incoming.contains(id)
        ? Wrap(
            runSpacing: 5,
            spacing: 6,
            children: [
              MomentButton(t.accept, () => s.respond(id, true), compact: true),
              MomentButton(
                t.reject,
                () => s.respond(id, false),
                compact: true,
                secondary: true,
              ),
            ],
          )
        : s.outgoing.contains(id)
        ? Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(t.pending, style: c.type.bodySmall),
              TextButton(
                onPressed: () => s.cancel(id),
                child: Text(t.withdraw),
              ),
            ],
          )
        : MomentButton(
            t.invite,
            () => s.request(id),
            compact: true,
            icon: LucideIcons.userPlus,
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: LayoutBuilder(
        builder: (c, b) =>
            !friend && b.maxWidth < 500 ||
                friend &&
                    GoRouterState.of(c).uri.path == '/friends/add' &&
                    b.maxWidth < 450
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [person, gap(10), action],
              )
            : Row(
                children: [
                  Expanded(child: person),
                  gap(8),
                  Flexible(
                    fit: FlexFit.loose,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: action,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
