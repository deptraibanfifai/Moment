import 'dart:typed_data';

import '../../app/shell.dart';
import '../../core/platform.dart' as media;
import '../../shared/ui.dart';
import '../auth/forms.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final s = ref.watch(vault), p = s.me, t = c.t;
    final own = s.shots.where((e) => e.own).toList();
    return PageFrame(
      t.profile,
      trailing: MomentIconButton(
        LucideIcons.settings,
        t.settings,
        () => c.go('/settings'),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MomentCard(
            Column(
              children: [
                MomentAvatar(p, size: 92),
                gap(12),
                Text(
                  p.name,
                  style: c.type.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                gap(4),
                Text(
                  '@${p.handle}',
                  style: c.type.bodyMedium!.copyWith(color: c.c.primary),
                ),
                if (p.bio.isNotEmpty) ...[
                  gap(12),
                  Text(p.bio, textAlign: TextAlign.center),
                ],
                gap(),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    MomentChip(
                      t.friendCount(s.friends.length),
                      tap: () => c.go('/friends'),
                      icon: LucideIcons.usersRound,
                    ),
                    MomentChip(
                      t.photoCount(own.length),
                      tap: () => c.go('/history?mode=sent'),
                      icon: LucideIcons.images,
                    ),
                  ],
                ),
                gap(18),
                MomentButton(
                  t.editProfile,
                  () => c.go('/setup-profile'),
                  icon: LucideIcons.pencil,
                  compact: true,
                ),
              ],
            ),
          ),
          gap(24),
          Text(t.recentMoments, style: c.type.headlineSmall),
          gap(),
          if (own.isEmpty)
            MomentEmptyState(t.emptyPhotos)
          else
            GridView.builder(
              shrinkWrap: true,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: own.take(9).length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: c.width < 370 ? 2 : 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemBuilder: (c, i) => MomentPhotoCard(
                own[i],
                tap: () => c.push('/moments/${own[i].id}'),
              ),
            ),
        ],
      ),
    );
  }
}

class EditProfile extends ConsumerStatefulWidget {
  const EditProfile({super.key});
  @override
  ConsumerState<EditProfile> createState() => _EditProfile();
}

class _EditProfile extends ConsumerState<EditProfile> {
  final key = GlobalKey<FormState>();
  final name = TextEditingController(),
      handle = TextEditingController(),
      bio = TextEditingController();
  Uint8List? image;
  bool picking = false;
  @override
  void initState() {
    super.initState();
    final s = ref.read(vault);
    name.text = s.me.name;
    handle.text = s.pendingName ?? s.me.handle;
    bio.text = s.me.bio;
    image = s.me.picture;
  }

  @override
  void dispose() {
    name.dispose();
    handle.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    setState(() => picking = true);
    try {
      final data = await media.pick(avatar: true);
      if (mounted && data != null) setState(() => image = data);
    } catch (_) {
      if (mounted) toast(context, context.t.badImage);
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  void save() {
    if (!key.currentState!.validate()) return;
    final p = ref.read(preferences);
    ref.read(vault).saveProfile(name.text, handle.text, bio.text, image);
    toast(context, context.t.saved);
    if (!p.active) {
      p.session(true);
      context.go('/camera');
    } else {
      context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext c) {
    final s = ref.watch(vault), active = ref.watch(preferences).active, t = c.t;
    return AuthLayout(
      active ? t.editProfile : t.setup,
      back: active ? '/profile' : '/register',
      Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: MomentAvatar(s.me, size: 88, image: image)),
            TextButton(
              onPressed: picking ? null : pick,
              child: Text(t.changeAvatar),
            ),
            gap(8),
            MomentTextField(
              t.displayName,
              name,
              max: 80,
              validate: (v) => v!.trim().isEmpty ? t.requiredName : null,
            ),
            gap(),
            MomentTextField(
              t.username,
              handle,
              icon: LucideIcons.atSign,
              validate: (v) => !Rules.username(v)
                  ? t.invalidName
                  : s.people
                        .skip(1)
                        .any((e) => e.handle == v!.trim().toLowerCase())
                  ? t.nameTaken
                  : null,
            ),
            gap(),
            MomentTextField(t.bio, bio, max: 280, lines: 2),
            gap(12),
            Text(t.memory, style: c.type.bodySmall),
            gap(),
            MomentButton(active ? t.save : t.done, picking ? null : save),
          ],
        ),
      ),
    );
  }
}
