import '../../app/shell.dart';
import '../../shared/ui.dart';
import 'editor.dart';

class SendPage extends ConsumerStatefulWidget {
  const SendPage({super.key});
  @override
  ConsumerState<SendPage> createState() => _Send();
}

class _Send extends ConsumerState<SendPage> {
  final caption = TextEditingController();
  final selected = <int>{};
  String query = '';
  bool busy = false;
  SendOutcome? issue;
  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() => busy = true);
    await Future<void>.delayed(context.motion(280));
    if (!mounted) return;
    final result = ref.read(vault).send(selected, caption.text);
    if (result == SendOutcome.ok) {
      toast(context, context.t.sentDone);
      context.go('/history');
    } else {
      setState(() {
        busy = false;
        issue = result;
        selected.removeWhere((i) => !ref.read(vault).friends.contains(i));
      });
    }
  }

  @override
  Widget build(BuildContext c) {
    final s = ref.watch(vault), t = c.t;
    if (s.edited == null) return const MissingDraft();
    final all = s.friends;
    final matches = all
        .map((i) => s.people[i])
        .where((p) => '${p.name} ${p.handle}'.toLowerCase().contains(query))
        .toList();
    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: c.compact ? 220 : 400),
            child: AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: MomentImage(bytes: s.edited, description: t.photos),
              ),
            ),
          ),
        ),
        gap(),
        MomentTextField(t.caption, caption, max: 200, lines: 2),
        gap(6),
        Text(t.memory, style: c.type.bodySmall),
        gap(),
      ],
    );
    final pinned =
        c.compact &&
        MediaQuery.sizeOf(c).height - MediaQuery.viewInsetsOf(c).bottom > 360;
    final send = MomentButton(
      busy
          ? t.sending
          : issue != null
          ? t.retry
          : selected.isEmpty
          ? t.send
          : t.sendCount(selected.length),
      selected.isEmpty ? null : submit,
      busy: busy,
      icon: LucideIcons.send,
    );
    final recipients = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(t.recipients, style: c.type.titleMedium)),
            TextButton(
              onPressed: all.isEmpty
                  ? null
                  : () => setState(() {
                      final clear = selected.containsAll(all);
                      selected.clear();
                      if (!clear) selected.addAll(all);
                    }),
              child: Text(
                all.isNotEmpty && selected.containsAll(all)
                    ? t.clearAll
                    : t.selectAll,
              ),
            ),
          ],
        ),
        MomentSearchBar((v) => setState(() => query = v.toLowerCase().trim())),
        gap(12),
        if (matches.isEmpty)
          MomentEmptyState(
            all.isEmpty ? t.noFriends : t.noResults,
            icon: LucideIcons.usersRound,
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: c.compact ? double.infinity : 300,
            ),
            child: ListView.builder(
              primary: false,
              physics: c.compact ? const NeverScrollableScrollPhysics() : null,
              shrinkWrap: true,
              itemCount: matches.length,
              itemBuilder: (c, i) {
                final p = matches[i], chosen = selected.contains(p.id);
                void toggle() => setState(() {
                  if (!selected.add(p.id)) selected.remove(p.id);
                  issue = null;
                });
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: MomentAvatar(p, selected: chosen),
                  title: Text(p.name, style: c.type.titleSmall),
                  subtitle: Text('@${p.handle}'),
                  onTap: toggle,
                  trailing: Checkbox(value: chosen, onChanged: (_) => toggle()),
                );
              },
            ),
          ),
        if (issue != null)
          Problem(issue == SendOutcome.full ? t.sendLimit : t.sendError),
        if (!pinned) ...[gap(16), send],
      ],
    );
    final page = PageFrame(
      t.sendMoment,
      max: 960,
      back: () => c.go('/editor'),
      LayoutBuilder(
        builder: (_, b) => b.maxWidth >= 670
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: preview),
                  gap(32),
                  Expanded(child: recipients),
                ],
              )
            : Column(children: [preview, recipients]),
      ),
    );
    if (!pinned) return page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: page),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: send,
        ),
      ],
    );
  }
}
