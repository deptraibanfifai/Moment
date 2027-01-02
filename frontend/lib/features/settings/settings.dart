import '../../app/shell.dart';
import '../../shared/ui.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final t = c.t, s = ref.watch(vault), p = ref.watch(preferences);
    Widget section(String title, Widget body) => Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: c.type.titleMedium),
          gap(10),
          MomentCard(body, padding: 14),
        ],
      ),
    );
    Widget link(String title, IconData icon, VoidCallback tap) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon, size: 20),
      title: Text(title, style: c.type.titleSmall),
      trailing: const Icon(LucideIcons.chevronRight, size: 18),
      onTap: tap,
    );
    return PageFrame(
      t.settings,
      max: 800,
      trailing: MomentChip(t.demo, selected: true),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section(
            t.account,
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: MomentAvatar(s.me),
              title: Text(s.me.name, style: c.type.titleMedium),
              subtitle: Text(
                '@${s.me.handle}',
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(LucideIcons.pencil, size: 20),
              onTap: () => c.go('/setup-profile'),
            ),
          ),
          section(
            t.appearance,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in [
                  (ThemeMode.dark, t.dark, LucideIcons.moon),
                  (ThemeMode.light, t.light, LucideIcons.sun),
                  (ThemeMode.system, t.system, LucideIcons.monitor),
                ])
                  MomentChip(
                    e.$2,
                    icon: e.$3,
                    selected: p.mode == e.$1,
                    tap: () => p.changeTheme(e.$1),
                  ),
              ],
            ),
          ),
          section(
            t.language,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in ['vi', 'en'])
                  MomentChip(
                    v == 'vi' ? t.vi : t.en,
                    icon: p.language == v ? LucideIcons.check : null,
                    selected: p.language == v,
                    tap: () => p.changeLanguage(v),
                  ),
              ],
            ),
          ),
          section(
            t.notifications,
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(t.notifyPref, style: c.type.titleSmall),
              value: s.badges,
              onChanged: (v) => s.preference(showBadge: v),
            ),
          ),
          section(
            t.security,
            Column(
              children: [
                link(
                  t.privacy,
                  LucideIcons.shield,
                  () => c.go('/settings/privacy'),
                ),
                link(
                  t.sessions,
                  LucideIcons.monitorSmartphone,
                  () => c.go('/settings/privacy'),
                ),
                link(
                  t.about,
                  LucideIcons.info,
                  () => sheet(
                    c,
                    Column(
                      children: [
                        const MomentLogo(),
                        gap(),
                        Text(t.tagline),
                        gap(10),
                        Text(t.memory, style: c.type.bodySmall),
                        gap(),
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: Text(t.close),
                        ),
                      ],
                    ),
                  ),
                ),
                link(t.resetDemo, LucideIcons.rotateCcw, () async {
                  if (await confirm(c, t.resetDemo, t.resetHint) && c.mounted) {
                    s.reset();
                    PaintingBinding.instance.imageCache.clear();
                    toast(c, t.saved);
                  }
                }),
              ],
            ),
          ),
          MomentButton(
            t.logout,
            () async {
              if (await confirm(c, t.logout, t.logoutHint) && c.mounted) {
                s.reset();
                PaintingBinding.instance.imageCache.clear();
                p.session(false);
                c.go('/welcome');
              }
            },
            secondary: true,
            icon: LucideIcons.logOut,
          ),
        ],
      ),
    );
  }
}

class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final s = ref.watch(vault), t = c.t;
    Future<void> revoke([Device? d]) async {
      if (await confirm(c, d == null ? t.revokeAll : t.revoke, t.revokeHint)) {
        s.revoke(d);
      }
    }

    return PageFrame(
      t.privacy,
      max: 790,
      back: () => c.go('/settings'),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.privacyHint,
            style: c.type.bodyMedium!.copyWith(color: c.c.onSurfaceVariant),
          ),
          gap(),
          MomentCard(
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(t.findable),
              value: s.discoverable,
              onChanged: (v) => s.preference(visible: v),
            ),
            padding: 12,
          ),
          gap(24),
          Text(t.devices, style: c.type.titleMedium),
          gap(10),
          MomentCard(
            Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.monitor),
                  title: Text(t.thisDevice, style: c.type.titleSmall),
                  subtitle: Text(t.activeNow),
                ),
                for (final d in s.devices)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(LucideIcons.smartphone),
                    title: Text(d.name, style: c.type.titleSmall),
                    subtitle: Text('${t.lastActive} · ${stamp(c, d.time)}'),
                    trailing: MomentIconButton(
                      LucideIcons.logOut,
                      t.revoke,
                      () => revoke(d),
                      plain: true,
                    ),
                  ),
                if (s.devices.isNotEmpty)
                  TextButton(
                    onPressed: revoke,
                    child: Text(t.revokeAll, textAlign: TextAlign.center),
                  ),
              ],
            ),
            padding: 14,
          ),
          gap(24),
          Text(t.blocked, style: c.type.titleMedium),
          gap(10),
          if (s.blocked.isEmpty)
            MomentEmptyState(t.noBlocked, icon: LucideIcons.shieldCheck)
          else
            MomentCard(
              Column(
                children: [
                  for (final id in s.blocked)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.people[id].name),
                      trailing: TextButton(
                        onPressed: () async {
                          if (await confirm(c, t.unblock, t.unblockHint)) {
                            s.unblock(id);
                          }
                        },
                        child: Text(t.unblock),
                      ),
                    ),
                ],
              ),
              padding: 12,
            ),
        ],
      ),
    );
  }
}
