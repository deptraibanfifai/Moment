import 'dart:typed_data';

import 'package:flutter_riverpod/legacy.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'models.dart';
import '../core/preferences.dart';

final vault = ChangeNotifierProvider((ref) => DemoRepository());

enum SendOutcome { ok, invalid, full }

class DemoRepository extends ChangeNotifier {
  DemoRepository() {
    _seed();
  }
  late List<Person> people;
  late List<Shot> shots;
  late Set<int> friends, incoming, outgoing, blocked;
  late List<Notice> notices;
  late List<Device> devices;
  bool badges = true, discoverable = true;
  Uint8List? source, edited;
  String? pendingName;
  CodeChallenge? challenge;
  bool recovering = false, verified = false;
  int _serial = 0;
  Person get me => people.first;
  int get unread => notices.where((e) => !e.read).length;
  void _seed() {
    final now = DateTime.now();
    people = peopleSeed();
    shots = shotSeed(now);
    notices = noticesSeed(now);
    devices = devicesSeed(now);
    friends = {1, 2, 3, 4, 5, 6, 7, 8};
    incoming = {9, 10};
    outgoing = {13};
    blocked = {};
  }

  void reset() {
    source = edited = null;
    badges = discoverable = true;
    pendingName = null;
    challenge = null;
    recovering = verified = false;
    _seed();
    notifyListeners();
  }

  void startCode(bool recovery, {String? handle}) {
    recovering = recovery;
    verified = false;
    pendingName = handle;
    resend();
  }

  void resend() {
    challenge = CodeChallenge(
      DateTime.now(),
      (427163 + (++_serial) * 137).toString().substring(0, 6),
    );
    notifyListeners();
  }

  void saveProfile(String name, String handle, String bio, Uint8List? image) {
    me.name = name.trim();
    me.handle = handle.trim().toLowerCase();
    me.bio = bio.trim();
    me.picture = image;
    pendingName = null;
    verified = false;
    notifyListeners();
  }

  void preference({bool? showBadge, bool? visible}) {
    badges = showBadge ?? badges;
    discoverable = visible ?? discoverable;
    notifyListeners();
  }

  void revoke([Device? device]) {
    if (device == null) {
      devices.clear();
    } else {
      devices.remove(device);
    }
    notifyListeners();
  }

  void read([Notice? item]) {
    for (final n in notices) {
      if (item == null || item == n) n.read = true;
    }
    notifyListeners();
  }

  Person? search(String query) {
    final exact = query.trim().replaceFirst(RegExp('^@'), '').toLowerCase();
    return people
        .where((p) => p.id != 0 && !blocked.contains(p.id) && p.handle == exact)
        .firstOrNull;
  }

  void request(int id) {
    if (id <= 0 ||
        id >= people.length ||
        blocked.contains(id) ||
        friends.contains(id) ||
        incoming.contains(id)) {
      return;
    }
    outgoing.add(id);
    notifyListeners();
  }

  void cancel(int id) {
    outgoing.remove(id);
    notifyListeners();
  }

  void respond(int id, bool accept) {
    if (!incoming.remove(id)) return;
    if (accept) friends.add(id);
    notices.removeWhere((n) => n.person == id && n.kind == NoticeKind.request);
    notifyListeners();
  }

  void remove(int id, {bool block = false}) {
    if (id == 0) return;
    if (block) blocked.add(id);
    friends.remove(id);
    incoming.remove(id);
    outgoing.remove(id);
    shots.removeWhere((s) => s.author == id);
    for (final s in shots.where((s) => s.own)) {
      s.recipients.remove(id);
      s.viewers.remove(id);
      s.reactions.remove(id);
    }
    notices.removeWhere((n) => n.person == id);
    notifyListeners();
  }

  void unblock(int id) {
    blocked.remove(id);
    notifyListeners();
  }

  Shot? find(String id) => shots.where((s) => s.id == id).firstOrNull;
  void discard() {
    source = edited = null;
  }

  void begin(Uint8List data) {
    source = data;
    edited = null;
  }

  bool validRecipients(Set<int> ids) =>
      ids.isNotEmpty && friends.containsAll(ids);
  SendOutcome send(Set<int> ids, String caption) {
    final bytes = edited;
    if (bytes == null ||
        !validRecipients(ids) ||
        caption.characters.length > 200) {
      return SendOutcome.invalid;
    }
    if (shots.fold<int>(bytes.length, (n, s) => n + (s.bytes?.length ?? 0)) >
        32 * 1024 * 1024) {
      return SendOutcome.full;
    }
    shots.insert(
      0,
      Shot(
        'local-${++_serial}',
        0,
        DateTime.now(),
        {...ids},
        caption: caption.trim(),
        bytes: bytes,
        viewers: <int>{},
      ),
    );
    discard();
    notifyListeners();
    return SendOutcome.ok;
  }

  void delete(Shot shot) {
    if (!shot.own) return;
    shots.remove(shot);
    notices.removeWhere((n) => n.shot == shot.id);
    notifyListeners();
  }

  void react(Shot shot, int choice) {
    if (!shots.contains(shot) || shot.own || !friends.contains(shot.author)) {
      return;
    }
    if (shot.reactions[0] == choice) {
      shot.reactions.remove(0);
    } else {
      shot.reactions[0] = choice;
    }
    notifyListeners();
  }
}
