import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';

import '../../core/platform.dart' as media;
import '../../demo/fixtures.dart';
import '../../shared/ui.dart';

class CameraPage extends ConsumerStatefulWidget {
  const CameraPage({super.key});
  @override
  ConsumerState<CameraPage> createState() => _CameraPage();
}

class _CameraPage extends ConsumerState<CameraPage>
    with WidgetsBindingObserver {
  int sample = 0, version = 0;
  bool active = false,
      front = true,
      light = false,
      canSwitch = false,
      torch = false,
      starting = false,
      shutter = false;
  String? issue;
  GoRouter? router;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    media.drop((data, error) {
      if (!mounted || !here) return;
      if (error != null) {
        setState(() => issue = 'invalid');
      } else {
        edit(data);
      }
    });
  }

  bool get here => router?.routeInformationProvider.value.uri.path == '/camera';
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (router == null) {
      router = GoRouter.of(context);
      router!.routeInformationProvider.addListener(routeChanged);
    }
  }

  void routeChanged() {
    if (!here) release();
  }

  void release() {
    version++;
    media.stop();
    active = false;
    starting = false;
    light = false;
  }

  @override
  void dispose() {
    router?.routeInformationProvider.removeListener(routeChanged);
    WidgetsBinding.instance.removeObserver(this);
    media.drop(null);
    release();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      setState(release);
    }
  }

  Future<void> start() async {
    if (starting) return;
    setState(() {
      issue = null;
      starting = true;
      active = false;
      light = false;
    });
    final id = ++version;
    try {
      final status = await media.start(front);
      if (!mounted || id != version || !here) return;
      setState(() {
        starting = false;
        active = status.startsWith('ready');
        canSwitch = status.contains('switch');
        torch = status.contains('torch');
        if (!active && status != 'cancel') issue = status;
      });
    } catch (_) {
      if (mounted && id == version) {
        setState(() {
          release();
          issue = 'unsupported';
        });
      }
    }
  }

  void edit(Uint8List? data) {
    if (!mounted || !here || data == null) return;
    release();
    ref.read(vault).begin(data);
    context.go('/editor');
  }

  String get path => 'assets/photos/${samples[sample]}.webp';
  Future<void> capture() async {
    if (shutter || starting) return;
    setState(() => shutter = true);
    try {
      final bytes = active
          ? await media.snapshot()
          : (await rootBundle.load(path)).buffer.asUint8List();
      if (!mounted) return;
      await Future<void>.delayed(context.motion(140));
      edit(bytes);
    } catch (_) {
      if (mounted) {
        setState(() {
          issue = 'busy';
          release();
        });
      }
    } finally {
      if (mounted) setState(() => shutter = false);
    }
  }

  Future<void> gallery() async {
    if (active || starting) setState(release);
    try {
      edit(await media.pick());
    } catch (_) {
      if (mounted) setState(() => issue = 'invalid');
    }
  }

  void cycle() {
    setState(() {
      sample = (sample + 1) % samples.length;
      issue = null;
    });
  }

  String errorText(BuildContext c) => switch (issue) {
    'denied' => c.t.denied,
    'none' => c.t.noCamera,
    'busy' => c.t.busy,
    'secure' => c.t.secure,
    'invalid' => c.t.badImage,
    _ => c.t.unsupported,
  };
  @override
  Widget build(BuildContext c) {
    final s = ref.watch(vault);
    final mobile = c.compact;
    final height = MediaQuery.sizeOf(c).height;
    return LayoutBuilder(
      builder: (c, b) {
        final split = b.maxWidth >= 845;
        final inset = c.width < 380
            ? 12.0
            : mobile
            ? 18.0
            : 30.0;
        final max = math.min(
          mobile ? 540.0 : 635.0,
          math.max(354.0, height - (mobile ? 240 : 267)),
        );
        final main = SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: Column(
            children: [
              if (mobile) ...[
                gap(12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => c.go('/profile'),
                      child: MomentAvatar(s.me, size: 40),
                    ),
                    const Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: MomentLogo(size: 29),
                      ),
                    ),
                    MomentBadge(
                      MomentIconButton(
                        LucideIcons.bell,
                        c.t.notifications,
                        () => c.go('/notifications'),
                      ),
                      s.badges ? s.unread : 0,
                    ),
                  ],
                ),
                gap(18),
              ] else
                gap(34),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: max),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!mobile) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.t.homeTitle,
                              style: c.type.headlineMedium,
                            ),
                          ),
                          MomentChip(
                            c.t.demo,
                            selected: true,
                            icon: LucideIcons.flaskConical,
                          ),
                        ],
                      ),
                      gap(6),
                      Text(
                        c.t.homeNote,
                        style: c.type.bodyMedium!.copyWith(
                          color: c.c.onSurfaceVariant,
                        ),
                      ),
                      gap(22),
                    ],
                    AspectRatio(
                      aspectRatio: 1,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(CurvesUI.photo),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (active)
                              media.video()
                            else
                              AnimatedSwitcher(
                                duration: c.motion(),
                                child: MomentImage(
                                  key: ValueKey(path),
                                  asset: path,
                                  description: c.t.sample,
                                ),
                              ),
                            const IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: InkTone.shade,
                                ),
                              ),
                            ),
                            if (!active)
                              Positioned(
                                top: 18,
                                left: 18,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(26),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          LucideIcons.image,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                        gap(6),
                                        Text(
                                          c.t.sample,
                                          style: c.type.labelMedium!.copyWith(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (active)
                              Positioned(
                                top: 16,
                                left: 16,
                                child: MomentIconButton(
                                  LucideIcons.x,
                                  c.t.stopCamera,
                                  () => setState(release),
                                  overlay: true,
                                ),
                              ),
                            if (active && torch)
                              Positioned(
                                top: 16,
                                right: 16,
                                child: MomentIconButton(
                                  light ? LucideIcons.zap : LucideIcons.zapOff,
                                  c.t.flash,
                                  () async {
                                    final result = await media.torch(!light);
                                    if (mounted) {
                                      if (result) {
                                        setState(() => light = !light);
                                      } else {
                                        toast(context, context.t.unsupported);
                                      }
                                    }
                                  },
                                  overlay: true,
                                ),
                              ),
                            if (!active)
                              Positioned(
                                left: 18,
                                right: 18,
                                bottom: 22,
                                child: Center(
                                  child: FilledButton.icon(
                                    onPressed: starting ? null : start,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 48),
                                      backgroundColor: Colors.black.withValues(
                                        alpha: .70,
                                      ),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 22,
                                        vertical: 13,
                                      ),
                                    ),
                                    icon: starting
                                        ? const SizedBox.square(
                                            dimension: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            LucideIcons.camera,
                                            size: 19,
                                          ),
                                    label: Text(
                                      issue == null
                                          ? c.t.openCamera
                                          : c.t.retry,
                                    ),
                                  ),
                                ),
                              ),
                            IgnorePointer(
                              child: AnimatedOpacity(
                                opacity: shutter ? 0.8 : 0,
                                duration: c.motion(130),
                                child: const ColoredBox(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (issue != null) Problem(errorText(c)),
                    gap(20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        MomentIconButton(
                          LucideIcons.images,
                          c.t.gallery,
                          gallery,
                          size: 24,
                        ),
                        MomentCaptureButton(
                          active ? c.t.shoot : c.t.useSample,
                          starting ? null : capture,
                        ),
                        if (!active)
                          MomentIconButton(
                            LucideIcons.shuffle,
                            c.t.another,
                            cycle,
                            size: 23,
                          )
                        else if (canSwitch)
                          MomentIconButton(
                            LucideIcons.switchCamera,
                            c.t.switchCamera,
                            () {
                              front = !front;
                              start();
                            },
                            size: 23,
                          )
                        else
                          const SizedBox.square(dimension: 44),
                      ],
                    ),
                    gap(12),
                    if (!mobile)
                      Text(
                        c.t.drop,
                        textAlign: TextAlign.center,
                        style: c.type.bodySmall,
                      ),
                    if (!split) ...[
                      gap(20),
                      _FriendsRow(s),
                      gap(16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          MomentChip(
                            c.t.demo,
                            selected: true,
                            icon: LucideIcons.flaskConical,
                          ),
                        ],
                      ),
                    ],
                    gap(24),
                  ],
                ),
              ),
            ],
          ),
        );
        return Row(
          children: [
            Expanded(child: main),
            if (split)
              SizedBox(
                width: b.maxWidth > 1120 ? 344 : 298,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(0, 34, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MomentCard(_FriendsRow(s)),
                      gap(28),
                      _Title(c.t.recentMoments, () => c.go('/history')),
                      gap(16),
                      if (s.shots.isEmpty) MomentEmptyState(c.t.emptyPhotos),
                      for (final shot in s.shots.take(4)) _Recent(s, shot),
                      gap(18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            LucideIcons.shieldCheck,
                            size: 18,
                            color: c.c.primary,
                          ),
                          gap(9),
                          Expanded(
                            child: Text(c.t.memory, style: c.type.bodySmall),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.title, this.action);
  final String title;
  final VoidCallback action;
  @override
  Widget build(BuildContext c) => Row(
    children: [
      Expanded(child: Text(title, style: c.type.titleMedium)),
      MomentIconButton(
        LucideIcons.arrowUpRight,
        c.t.seeAll,
        action,
        plain: true,
        size: 19,
      ),
    ],
  );
}

class _FriendsRow extends StatelessWidget {
  const _FriendsRow(this.s);
  final DemoRepository s;
  @override
  Widget build(BuildContext c) => Column(
    children: [
      _Title(c.t.closeFriends, () => c.go('/friends')),
      gap(8),
      SizedBox(
        height: 66 + MediaQuery.textScalerOf(c).scale(14) * 1.4,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(c).copyWith(
            dragDevices: {
              ...ScrollConfiguration.of(c).dragDevices,
              PointerDeviceKind.mouse,
            },
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: s.friends.length + 1,
            separatorBuilder: (_, _) => gap(5),
            itemBuilder: (c, i) {
              final person = i == s.friends.length
                  ? null
                  : s.people[s.friends.elementAt(i)];
              return SizedBox(
                width: 60,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => c.go(
                    person == null
                        ? '/friends/add'
                        : '/history?friend=${person.id}',
                  ),
                  child: Column(
                    children: [
                      if (person != null)
                        MomentAvatar(person, size: 50)
                      else
                        SizedBox.square(
                          dimension: 50,
                          child: MomentIconButton(
                            LucideIcons.plus,
                            c.t.addFriend,
                            () => c.go('/friends/add'),
                          ),
                        ),
                      gap(6),
                      Text(
                        person?.name.split(' ').last ?? c.t.addFriend,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.type.bodySmall,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}

class _Recent extends StatelessWidget {
  const _Recent(this.s, this.shot);
  final DemoRepository s;
  final Shot shot;
  @override
  Widget build(BuildContext c) {
    final p = s.people[shot.author];
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: InkWell(
        onTap: () => c.go('/moments/${shot.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 68,
              child: MomentPhotoCard(shot, pixels: 160, radius: 14),
            ),
            gap(13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shot.own ? c.t.you : p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: c.type.titleSmall,
                  ),
                  gap(4),
                  Text(stamp(c, shot.time), style: c.type.bodySmall),
                ],
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: c.c.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class MomentCaptureButton extends StatelessWidget {
  const MomentCaptureButton(this.label, this.tap, {super.key});
  final String label;
  final VoidCallback? tap;
  @override
  Widget build(BuildContext c) => Container(
    width: 78,
    height: 78,
    padding: const EdgeInsets.all(3),
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: InkTone.accent,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(c).scaffoldBackgroundColor,
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: IconButton.filled(
          tooltip: label,
          onPressed: tap,
          style: IconButton.styleFrom(
            backgroundColor: c.dark ? InkTone.white : InkTone.ink,
            foregroundColor: c.dark ? InkTone.ink : InkTone.white,
          ),
          icon: const Icon(LucideIcons.camera, size: 28),
        ),
      ),
    ),
  );
}
