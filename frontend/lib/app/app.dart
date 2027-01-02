import 'dart:async';

import '../shared/ui.dart';
import '../core/platform.dart' as platform;
import '../l10n/generated/strings.dart';
import '../features/auth/welcome.dart';
import '../features/auth/forms.dart';
import '../features/auth/otp.dart';
import '../features/camera/camera.dart';
import '../features/editor/editor.dart';
import '../features/editor/send.dart';
import '../features/moments/feed.dart';
import '../features/moments/history.dart';
import '../features/friends/friends.dart';
import '../features/notifications/inbox.dart';
import '../features/profile/profile.dart';
import '../features/settings/settings.dart';
import 'shell.dart';

const protected = [
  '/camera',
  '/editor',
  '/send',
  '/moments',
  '/history',
  '/friends',
  '/friends/add',
  '/friends/requests',
  '/notifications',
  '/profile',
  '/settings',
  '/settings/privacy',
];
bool validPath(String location) {
  final uri = Uri.tryParse(location);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return false;
  return protected.contains(uri.path) ||
      RegExp(r'^/moments/[A-Za-z0-9-]+$').hasMatch(uri.path);
}

class MomentApp extends ConsumerStatefulWidget {
  const MomentApp({super.key, this.initial});
  final String? initial;
  @override
  ConsumerState<MomentApp> createState() => _App();
}

class _App extends ConsumerState<MomentApp> {
  late final GoRouter router;
  bool offline = false;
  @override
  void initState() {
    super.initState();
    final prefs = ref.read(preferences);
    router = GoRouter(
      initialLocation: widget.initial,
      refreshListenable: prefs,
      redirect: (c, state) {
        final path = state.uri.path;
        final next = state.uri.queryParameters['next'] ?? '';
        if (path == '/') return prefs.active ? '/camera' : '/welcome';
        if (!prefs.active && validPath(path)) {
          return Uri(
            path: '/welcome',
            queryParameters: {'next': state.uri.toString()},
          ).toString();
        }
        if (prefs.active &&
            [
              '/welcome',
              '/login',
              '/register',
              '/forgot-password',
              '/verify-email',
              '/reset-password',
            ].contains(path)) {
          return validPath(next) ? next : '/camera';
        }
        if ([
          '/verify-email',
          '/reset-password',
          '/setup-profile',
        ].contains(path)) {
          if (!prefs.demo) return '/welcome';
          final data = ref.read(vault);
          if (path == '/verify-email' &&
              (data.challenge == null || data.verified)) {
            return '/login';
          }
          if (path == '/reset-password' &&
              (!data.verified || !data.recovering)) {
            return '/forgot-password';
          }
          if (path == '/setup-profile' &&
              !prefs.active &&
              (!data.verified || data.recovering)) {
            return '/register';
          }
        }
        return null;
      },
      errorBuilder: (c, _) => Scaffold(
        body: Center(
          child: MomentEmptyState(
            c.t.unknown,
            icon: LucideIcons.map,
            action: MomentButton(c.t.back, () => c.go('/')),
          ),
        ),
      ),
      routes: [
        route('/', (_, _) => const Splash()),
        route(
          '/welcome',
          (_, s) => Welcome(next: s.uri.queryParameters['next']),
        ),
        for (final mode in AuthMode.values)
          route(mode.path, (_, _) => AuthForm(mode)),
        route('/verify-email', (_, _) => const OtpPage()),
        route('/setup-profile', (_, _) => const EditProfile()),
        ShellRoute(
          builder: (c, s, child) => Shell(path: s.uri.path, child: child),
          routes: [
            route('/camera', (_, _) => const CameraPage()),
            route('/editor', (_, _) => const EditorPage()),
            route('/send', (_, _) => const SendPage()),
            route('/moments', (_, _) => const FeedPage()),
            route(
              '/moments/:id',
              (_, s) => DetailPage(s.pathParameters['id']!),
            ),
            route('/history', (_, _) => const HistoryPage()),
            for (final tab in FriendTab.values)
              route(tab.path, (_, _) => FriendsPage(tab)),
            route('/notifications', (_, _) => const Inbox()),
            route('/profile', (_, _) => const ProfilePage()),
            route('/settings', (_, _) => const SettingsPage()),
            route('/settings/privacy', (_, _) => const PrivacyPage()),
          ],
        ),
      ],
    );
    platform.online((on) {
      if (mounted && offline == on) setState(() => offline = !on);
    });
    if (!prefs.ready) unawaited(prefs.load());
  }

  GoRoute route(
    String path,
    Widget Function(BuildContext, GoRouterState) page,
  ) => GoRoute(
    path: path,
    pageBuilder: (c, s) {
      final duration = c.motion(205);
      return CustomTransitionPage(
        key: s.pageKey,
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        child: page(c, s),
        transitionsBuilder: (_, animation, _, child) {
          final curve = animation.drive(CurveTween(curve: Curves.easeOut));
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .015),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
      );
    },
  );
  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final p = ref.watch(preferences);
    platform.locale(p.language);
    final app = MaterialApp.router(
      title: 'Moment',
      routerConfig: router,
      locale: Locale(p.language),
      localizationsDelegates: Strings.localizationsDelegates,
      supportedLocales: Strings.supportedLocales,
      theme: momentTheme(Brightness.light),
      darkTheme: momentTheme(Brightness.dark),
      themeMode: p.mode,
      debugShowCheckedModeBanner: false,
      themeAnimationDuration: c.motion(),
      builder: (c, child) => Column(
        children: [
          if (offline)
            Material(
              color: c.c.surfaceContainer,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.wifiOff),
                      gap(10),
                      Expanded(
                        child: Text(c.t.offline, style: c.type.bodySmall),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(child: child!),
        ],
      ),
    );
    if (p.ready) return app;
    return MaterialApp(
      locale: Locale(p.language),
      localizationsDelegates: Strings.localizationsDelegates,
      supportedLocales: Strings.supportedLocales,
      theme: momentTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      builder: (_, _) => const Splash(),
    );
  }
}

class Splash extends StatelessWidget {
  const Splash({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
    body: Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .78, end: 1),
        duration: c.motion(260),
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: const MomentLogo(size: 74, word: false),
      ),
    ),
  );
}
