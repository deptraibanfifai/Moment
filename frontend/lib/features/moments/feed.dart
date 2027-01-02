import 'dart:math' as math;

import 'package:flutter/services.dart';

import '../../app/shell.dart';
import '../../shared/ui.dart';

class FeedPage extends ConsumerStatefulWidget {
  const FeedPage({super.key});
  @override
  ConsumerState<FeedPage> createState() => _Feed();
}

class _Feed extends ConsumerState<FeedPage> {
  int index = 0;
  @override
  Widget build(BuildContext c) {
    final s = ref.watch(vault);
    final items = s.shots;
    if (items.isEmpty) {
      return PageFrame(
        c.t.moments,
        MomentEmptyState(
          c.t.emptyPhotos,
          action: MomentButton(c.t.camera, () => c.go('/camera')),
        ),
      );
    }
    index = index.clamp(0, items.length - 1);
    final shot = items[index];
    void move(int delta) =>
        setState(() => index = (index + delta).clamp(0, items.length - 1));
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MomentIconButton(
          LucideIcons.chevronLeft,
          c.t.previous,
          index == 0 ? null : () => move(-1),
        ),
        gap(6),
        MomentIconButton(
          LucideIcons.chevronRight,
          c.t.following,
          index + 1 >= items.length ? null : () => move(1),
        ),
      ],
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => move(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => move(1),
      },
      child: Focus(
        autofocus: true,
        child: PageFrame(
          c.t.moments,
          max: _width(c),
          trailing: controls,
          GestureDetector(
            onHorizontalDragEnd: (d) {
              if (d.primaryVelocity!.abs() > 110) {
                move(d.primaryVelocity! < 0 ? 1 : -1);
              }
            },
            child: AnimatedSwitcher(
              duration: c.motion(),
              child: PhotoStory(shot, key: ValueKey(shot.id)),
            ),
          ),
        ),
      ),
    );
  }
}

double _width(BuildContext c) =>
    math.min(710, math.max(456, MediaQuery.sizeOf(c).height - 205));

class DetailPage extends ConsumerWidget {
  const DetailPage(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final s = ref.watch(vault);
    final photo = s.find(id);
    void back() {
      if (c.canPop()) {
        c.pop();
      } else {
        c.go('/moments');
      }
    }

    return PageFrame(
      c.t.detail,
      max: _width(c),
      back: back,
      photo == null
          ? MomentEmptyState(c.t.notFound, action: MomentButton(c.t.back, back))
          : PhotoStory(photo, detail: true),
    );
  }
}

class PhotoStory extends ConsumerWidget {
  const PhotoStory(this.photo, {super.key, this.detail = false});
  final Shot photo;
  final bool detail;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final s = ref.watch(vault),
        p = ref.read(vault).people[photo.author],
        t = c.t;
    final viewers = photo.viewers
        .where(s.friends.contains)
        .map((i) => s.people[i])
        .toList();
    void full() => showDialog<void>(
      context: c,
      useSafeArea: false,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  maxScale: 4,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: MomentImage(
                      asset: photo.bytes == null
                          ? 'assets/photos/${photo.sample}.webp'
                          : null,
                      bytes: photo.bytes,
                      pixels: 1600,
                      description: photo.text(c.vi),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                top: 16,
                child: MomentIconButton(
                  LucideIcons.x,
                  t.close,
                  () => Navigator.pop(ctx),
                  overlay: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            MomentAvatar(p, size: 42),
            gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(photo.own ? t.you : p.name, style: c.type.titleMedium),
                  Text(
                    stamp(c, photo.time, full: detail),
                    style: c.type.bodySmall,
                  ),
                ],
              ),
            ),
            if (detail && photo.own)
              MomentIconButton(LucideIcons.trash2, t.deletePhoto, () async {
                if (await confirm(c, t.deletePhoto, t.deleteHint) &&
                    c.mounted) {
                  s.delete(photo);
                  c.go('/history');
                }
              }, plain: true),
            MomentIconButton(
              detail ? LucideIcons.maximize2 : LucideIcons.arrowUpRight,
              detail ? t.viewFull : t.detail,
              detail ? full : () => c.push('/moments/${photo.id}'),
              plain: true,
            ),
          ],
        ),
        gap(14),
        MomentPhotoCard(
          photo,
          pixels: 1100,
          radius: 28,
          tap: detail ? full : () => c.push('/moments/${photo.id}'),
          overlay: photo.text(c.vi).isEmpty
              ? null
              : Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        photo.text(c.vi),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: c.type.titleSmall!.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                ),
        ),
        gap(),
        if (detail && photo.text(c.vi).isNotEmpty) ...[
          Text(photo.text(c.vi), style: c.type.bodyMedium),
          gap(),
        ],
        if (!photo.own)
          MomentReactionBar(photo)
        else ...[
          Row(
            children: [
              MomentAvatarStack(viewers),
              gap(8),
              Expanded(
                child: Text(
                  viewers.isEmpty ? t.notSeen : '${t.seen} · ${viewers.length}',
                  style: c.type.bodySmall,
                ),
              ),
              Icon(
                LucideIcons.heart,
                color: c.c.secondary,
                size: 18,
                semanticLabel: t.reaction,
              ),
              gap(6),
              Text('${photo.reactions.length}'),
            ],
          ),
          if (detail)
            for (final v in viewers)
              ListTile(
                leading: MomentAvatar(v, size: 36),
                title: Text(v.name),
                trailing: photo.reactions.containsKey(v.id)
                    ? Icon(
                        reactionIcons[photo.reactions[v.id]!],
                        color: c.c.secondary,
                      )
                    : null,
              ),
        ],
      ],
    );
  }
}

const reactionIcons = [
  LucideIcons.heart,
  LucideIcons.laugh,
  LucideIcons.sparkles,
  LucideIcons.flame,
];

class MomentReactionBar extends ConsumerWidget {
  const MomentReactionBar(this.photo, {super.key});
  final Shot photo;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final labels = [c.t.love, c.t.smile, c.t.amaze, c.t.fire];
    ref.watch(vault);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, icon) in reactionIcons.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: AnimatedScale(
              scale: photo.reactions[0] == i ? 1.16 : 1,
              duration: c.motion(170),
              curve: Curves.easeOutBack,
              child: Semantics(
                selected: photo.reactions[0] == i,
                child: MomentBadge(
                  MomentIconButton(
                    icon,
                    labels[i],
                    () => ref.read(vault).react(photo, i),
                    active: photo.reactions[0] == i,
                  ),
                  photo.reactions[0] == i ? 1 : 0,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
