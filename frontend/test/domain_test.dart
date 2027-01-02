import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:moment_app/shared/ui.dart';

void main() {
  test(
    'Vietnamese dark preferences are the default and can be changed',
    () async {
      final p = Preferences();
      await p.load();
      expect(p.language, 'vi');
      expect(p.mode, ThemeMode.dark);
      await p.changeLanguage('en');
      await p.changeTheme(ThemeMode.system);
      expect(p.language, 'en');
      expect(p.mode, ThemeMode.system);
      p.session(true);
      expect(p.active, isFalse);
    },
  );
  test('each responsive threshold has exact bounds', () {
    for (final e in {
      320: 0,
      479: 0,
      480: 1,
      767: 1,
      768: 2,
      1023: 2,
      1024: 3,
      1439: 3,
      1440: 4,
      1920: 4,
    }.entries) {
      expect(band(e.key.toDouble()).index, e.value);
    }
  });
  test('Email', () {
    expect(Rules.email('bad @x.net'), isFalse);
    expect(Rules.email(' a+b@campus.edu '), isTrue);
  });
  test('Password', () {
    expect(Rules.password('a123'), isFalse);
    expect(Rules.password('sufficient1'), isTrue);
  });
  test('Normalized usernames', () {
    expect(Rules.username('Li_3'), isTrue);
    expect(Rules.username('a'), isFalse);
    expect(Rules.username('a.b'), isFalse);
    expect(Rules.username('a' * 25), isFalse);
  });
  test('Challenge has a 60s cooldown and 5 min expiration, no replay', () {
    final now = DateTime(2026, 1, 1);
    final code = CodeChallenge(now, '123456');
    expect(code.wait(now), 60);
    expect(code.wait(now.add(const Duration(minutes: 1))), 0);
    expect(code.check('123456', now), isTrue);
    expect(code.check('123456', now), isFalse);
    final other = CodeChallenge(now, '123456');
    expect(other.check('123456', now.add(const Duration(minutes: 5))), isFalse);
    for (int i = 0; i < 5; i++) {
      other.check('000000', now);
    }
    expect(other.check('123456', now), isFalse);
  });
  test('Request, cancellation, crossed request, acceptance and exact name', () {
    final s = DemoRepository();
    expect(s.search('mai'), isNull);
    expect(s.search('@MAIPHUONG')!.id, 11);
    s.request(11);
    s.request(11);
    expect(s.outgoing.where((x) => x == 11), hasLength(1));
    s.cancel(11);
    expect(s.outgoing, isNot(contains(11)));
    s.request(9);
    expect(s.outgoing, isNot(contains(9)));
    s.respond(9, true);
    expect(s.friends, contains(9));
    expect(s.incoming, isNot(contains(9)));
    s.respond(10, false);
    expect(s.friends, isNot(contains(10)));
  });
  test(
    'Revoking friendship hides old photos, reactions and notices permanently',
    () {
      final s = DemoRepository();
      final own = s.find('s3')!;
      s.remove(1, block: true);
      expect(s.find('s0'), isNull);
      expect(s.search('thanhha'), isNull);
      expect(own.viewers, isNot(contains(1)));
      expect(own.reactions.containsKey(1), isFalse);
      expect(s.notices.where((n) => n.person == 1), isEmpty);
      s.unblock(1);
      expect(s.friends, isNot(contains(1)));
      expect(s.find('s0'), isNull);
    },
  );
  test('Send is atomic, snapshots recipient IDs, enforces 200 graphemes', () {
    final s = DemoRepository();
    final ids = {1, 2};
    s.edited = Uint8List.fromList([1, 2]);
    expect(s.validRecipients({0}), isFalse);
    expect(s.validRecipients({}), isFalse);
    expect(s.send({1, 9}, ''), SendOutcome.invalid);
    expect(s.send(ids, 'a' * 201), SendOutcome.invalid);
    expect(s.send(ids, 'a\u0301' * 200), SendOutcome.ok);
    ids.clear();
    final photo = s.shots.first;
    expect(photo.recipients, {1, 2});
    expect(s.edited, isNull);
    s.delete(photo);
    expect(s.find(photo.id), isNull);
    s.delete(s.shots.first);
    expect(s.shots, hasLength(30));
  });
  test('Only recipients can react, choose one and remove', () {
    final s = DemoRepository();
    final shot = s.shots.first;
    s.react(shot, 1);
    s.react(shot, 2);
    expect(shot.reactions, {0: 2});
    s.react(shot, 2);
    expect(shot.reactions, isEmpty);
    final own = s.find('s3')!;
    s.react(own, 0);
    expect(own.reactions.containsKey(0), isFalse);
  });
  test('Notifications, sessions and reset', () {
    final s = DemoRepository();
    final n = s.unread;
    s.read(s.notices.first);
    expect(s.unread, n - 1);
    s.read();
    expect(s.unread, 0);
    s.revoke(s.devices.last);
    expect(s.devices, hasLength(1));
    s.revoke();
    expect(s.devices, isEmpty);
    s.reset();
    expect(s.unread, n);
    expect(s.devices, hasLength(2));
  });
}
