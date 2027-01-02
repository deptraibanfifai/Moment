import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment_app/app/app.dart';
import 'package:moment_app/features/editor/crop.dart';
import 'package:moment_app/shared/ui.dart';

const sizes = [
  Size(320, 568),
  Size(360, 800),
  Size(390, 844),
  Size(430, 932),
  Size(768, 1024),
  Size(1024, 768),
  Size(1366, 768),
  Size(1440, 900),
  Size(1920, 1080),
  Size(844, 390),
  Size(375, 812),
  Size(412, 915),
  Size(820, 1180),
  Size(1280, 720),
  Size(1536, 864),
  Size(767, 900),
  Size(1023, 768),
];
Future<(Preferences, DemoRepository)> boot(
  WidgetTester tester, {
  String path = '/welcome',
  bool active = false,
  bool demo = true,
  Size size = const Size(390, 844),
  bool loading = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final p = Preferences(demo: demo)
    ..active = active
    ..ready = !loading;
  final db = DemoRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferences.overrideWith((_) => p),
        vault.overrideWith((_) => db),
      ],
      child: MomentApp(initial: path),
    ),
  );
  await tester.pumpAndSettle();
  return (p, db);
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last));
void main() {
  testWidgets('Demo restores filtered history on a protected deep link', (
    t,
  ) async {
    await boot(t, path: '/history?mode=sent&friend=1');
    await tap(t, find.text('Trải nghiệm Demo'));
    expect(
      routerOf(t).routeInformationProvider.value.uri.toString(),
      '/history?mode=sent&friend=1',
    );
    expect(validPath('//external.example/history'), isFalse);
  });
  testWidgets('Splash restores Vietnamese dark welcome', (t) async {
    await boot(t, loading: true);
    expect(find.text('Gửi nhau những'), findsOneWidget);
    expect(find.text('Trải nghiệm Demo'), findsOneWidget);
  });
  testWidgets('Production cannot enter a demo session or post credentials', (
    t,
  ) async {
    await boot(t, demo: false, path: '/camera');
    expect(find.text('Trải nghiệm Demo'), findsNothing);
    await tap(t, find.text('Đăng nhập'));
    await tap(t, find.text('Đăng nhập').last);
    expect(find.text('Nhập địa chỉ email hợp lệ.'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(0), 'fake@example.test');
    await t.enterText(find.byType(TextFormField).at(1), 'example123');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(find.textContaining('chưa kết nối'), findsOneWidget);
  });
  testWidgets('Welcome to camera, unsupported camera and draft after refresh', (
    t,
  ) async {
    await boot(t);
    await tap(t, find.text('Trải nghiệm Demo'));
    expect(find.text('Bật camera'), findsOneWidget);
    await tap(t, find.text('Bật camera'));
    expect(find.textContaining('chưa hỗ trợ camera'), findsOneWidget);
    final r = routerOf(t);
    for (final path in ['/editor', '/send']) {
      r.go(path);
      await t.pumpAndSettle();
      expect(find.textContaining('Không còn ảnh nháp'), findsOneWidget);
    }
  });
  testWidgets('Register, wrong OTP, paste demo code, profile setup', (t) async {
    final (p, s) = await boot(t, path: '/register');
    final fields = find.byType(TextFormField);
    for (final (i, v) in [
      'sample@example.test',
      'newuser',
      'example123',
      'example123',
    ].indexed) {
      await t.enterText(fields.at(i), v);
    }
    await tap(t, find.text('Tạo tài khoản'));
    expect(find.text('Xác minh email'), findsOneWidget);
    await t.enterText(find.byType(TextField), '111111');
    await t.pump();
    await tap(t, find.text('Xác nhận mã'));
    expect(find.textContaining('chưa đúng'), findsOneWidget);
    await t.enterText(find.byType(TextField), s.challenge!.code);
    await t.pump();
    await tap(t, find.text('Xác nhận mã'));
    expect(find.text('Thiết lập hồ sơ'), findsOneWidget);
    await tap(t, find.text('Hoàn tất'));
    expect(p.active, isTrue);
    expect(s.me.handle, 'newuser');
  });
  testWidgets('Recovery is demo only, consumes the code once', (t) async {
    final (_, s) = await boot(t, path: '/forgot-password');
    await t.enterText(find.byType(TextFormField), 'sample@example.test');
    await tap(t, find.text('Gửi mã xác minh'));
    await t.enterText(find.byType(TextField), s.challenge!.code);
    await t.pump();
    await tap(t, find.text('Xác nhận mã'));
    for (final i in [0, 1]) {
      await t.enterText(find.byType(TextFormField).at(i), 'example123');
    }
    await tap(t, find.text('Đặt lại mật khẩu').last);
    expect(find.text('Đăng nhập'), findsWidgets);
    expect(s.challenge, isNull);
  });
  testWidgets('Editor decodes, rotates, flips and resets a local image', (
    t,
  ) async {
    final (_, s) = await boot(
      t,
      active: true,
      path: '/camera',
      size: sizes.first,
    );
    final data = await rootBundle.load('assets/photos/2.webp');
    s.begin(data.buffer.asUint8List());
    routerOf(t).go('/editor');
    await t.pump();
    for (var i = 0; i < 100 && find.text('Xoay').evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.pumpAndSettle();
    for (final label in ['Xoay', 'Lật', 'Đặt lại']) {
      await tap(t, find.text(label));
    }
    expect(find.text('Tiếp tục'), findsOneWidget);
    expect(s.source, isNotNull);
  });
  testWidgets('Pick recipients, local send and history', (t) async {
    final (_, s) = await boot(t, active: true, path: '/camera');
    final data = await rootBundle.load('assets/photos/2.webp');
    s.begin(data.buffer.asUint8List());
    s.edited = s.source;
    routerOf(t).go('/send');
    await t.pumpAndSettle();
    await tap(t, find.text('Thanh Hà').first);
    await t.enterText(find.byType(TextFormField), 'Testing');
    await tap(t, find.text('Gửi cho 1 bạn'));
    expect(s.shots.first.caption, 'Testing');
    expect(s.shots.first.recipients, {1});
    expect(find.text('Lịch sử'), findsWidgets);
  });
  testWidgets('Feed keyboard, open detail, react, fullscreen and close', (
    t,
  ) async {
    final (_, s) = await boot(t, active: true, path: '/moments');
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pumpAndSettle();
    expect(find.text('Quang Huy'), findsOneWidget);
    await tap(t, find.byIcon(LucideIcons.arrowUpRight));
    await tap(t, find.byIcon(LucideIcons.heart));
    expect(s.shots[1].reactions[0], 0);
    await tap(t, find.byIcon(LucideIcons.maximize2));
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tap(t, find.byIcon(LucideIcons.x));
  });
  testWidgets('Search friend, pending, accept request and clear unread', (
    t,
  ) async {
    final (_, s) = await boot(t, path: '/friends', active: true);
    await tap(t, find.byIcon(LucideIcons.userPlus));
    await t.enterText(find.byType(TextField), 'maiphuong');
    await t.pumpAndSettle();
    await tap(t, find.text('Kết bạn'));
    expect(s.outgoing, contains(11));
    expect(find.text('Đã gửi lời mời'), findsOneWidget);
    final r = routerOf(t);
    r.go('/friends/requests');
    await t.pumpAndSettle();
    await tap(t, find.text('Đồng ý'));
    expect(s.friends, contains(9));
    r.go('/friends');
    await t.pumpAndSettle();
    expect(find.text('Khánh Vy'), findsOneWidget);
    r.go('/notifications');
    await t.pumpAndSettle();
    await tap(t, find.byIcon(LucideIcons.check).first);
    expect(s.unread, 1);
    await tap(t, find.byIcon(LucideIcons.checkCheck));
    expect(s.unread, 0);
  });
  testWidgets('Edit profile, switch language, light, privacy and logout', (
    t,
  ) async {
    final (p, s) = await boot(t, path: '/profile', active: true);
    await tap(t, find.text('Chỉnh sửa hồ sơ'));
    await t.enterText(find.byType(TextFormField).first, 'New name');
    await tap(t, find.text('Lưu thay đổi'));
    expect(s.me.name, 'New name');
    final r = routerOf(t);
    r.go('/settings');
    await t.pumpAndSettle();
    await tap(t, find.text('English'));
    expect(p.language, 'en');
    await tap(t, find.text('Light'));
    expect(p.mode, ThemeMode.light);
    await tap(t, find.text('Privacy'));
    expect(find.text('Devices'), findsOneWidget);
    await tap(t, find.text('Sign out other devices'));
    await tap(t, find.text('Sign out other devices').last);
    expect(s.devices, isEmpty);
    r.go('/settings');
    await t.pumpAndSettle();
    await tap(t, find.text('Log out'));
    await tap(t, find.text('Log out').last);
    expect(p.active, isFalse);
    expect(find.text('Try the demo'), findsOneWidget);
  });
  test('Photo transform encodes new square pixels and respects zoom', () async {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    for (final (i, color) in [
      Colors.red,
      Colors.green,
      Colors.blue,
      Colors.yellow,
    ].indexed) {
      canvas.drawRect(
        Rect.fromLTWH((i % 2) * 20, (i ~/ 2) * 20, 20, 20),
        Paint()..color = color,
      );
    }
    final picture = rec.endRecording();
    final original = await picture.toImage(40, 40);
    picture.dispose();
    final crop = Crop();
    final first = await crop.export(original);
    crop.turns = 1;
    final rotated = await crop.export(original);
    crop.flipped = true;
    final flipped = await crop.export(original);
    expect(first, isNot(orderedEquals(rotated)));
    expect(rotated, isNot(orderedEquals(flipped)));
    crop.zoom = 2;
    crop.offset = const Offset(2, 3);
    crop.bound(original);
    expect(crop.offset, const Offset(.5, .5));
    final output = await decodePhoto(await crop.export(original));
    expect(output.width, 20);
    expect(output.height, 20);
    output.dispose();
    original.dispose();
  });
  testWidgets('Large text, reduced motion and narrow navigation', (t) async {
    final platform = t.platformDispatcher;
    platform.textScaleFactorTestValue = 1.3;
    platform.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(platform.clearTextScaleFactorTestValue);
    addTearDown(platform.clearAccessibilityFeaturesTestValue);
    final (p, _) = await boot(t, size: sizes.first);
    final r = routerOf(t);
    expect(t.element(find.byType(Scaffold).last).motion(), Duration.zero);
    p.session(true);
    await t.pumpAndSettle();
    for (final path in [
      '/camera',
      '/moments',
      '/friends',
      '/settings',
      '/profile',
      '/history',
      '/notifications',
    ]) {
      r.go(path);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: path);
    }
  });
  for (final size in sizes) {
    testWidgets(
      'Responsive ${size.width} x ${size.height} dark vi and light en',
      (t) async {
        final (p, s) = await boot(t, size: size);
        final r = routerOf(t);
        for (final light in [false, true]) {
          if (light) {
            await p.changeLanguage('en');
            await p.changeTheme(ThemeMode.light);
            await t.pumpAndSettle();
          }
          for (final path in [
            '/welcome',
            '/login',
            '/register',
            '/forgot-password',
          ]) {
            r.go(path);
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: path);
          }
          p.session(true);
          await t.pumpAndSettle();
          for (final path in [
            '/camera',
            '/moments',
            '/moments/s0',
            '/moments/s3',
            '/history',
            '/friends',
            '/friends/add',
            '/friends/requests',
            '/notifications',
            '/profile',
            '/setup-profile',
            '/settings',
            '/settings/privacy',
            '/editor',
            '/send',
          ]) {
            r.go(path);
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: path);
          }
          expect(s.shots.length, 30);
          p.session(false);
          await t.pumpAndSettle();
        }
      },
    );
  }
}
