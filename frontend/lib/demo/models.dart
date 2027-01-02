import 'dart:typed_data';

class Person {
  Person(this.id, this.name, this.handle, {this.bio = '', this.picture});
  final int id;
  String name, handle, bio;
  Uint8List? picture;
  String get avatar => 'assets/avatars/$id.webp';
}

class Shot {
  Shot(
    this.id,
    this.author,
    this.time,
    this.recipients, {
    this.sample,
    this.bytes,
    this.caption = '',
    this.translation,
    this.viewers = const {},
    Map<int, int>? reactions,
  }) : reactions = reactions ?? {};
  final String id;
  final int author;
  final DateTime time;
  final int? sample;
  final Uint8List? bytes;
  final String caption;
  final String? translation;
  final Set<int> recipients, viewers;
  final Map<int, int> reactions;
  bool get own => author == 0;
  String text(bool vi) => vi ? caption : translation ?? caption;
}

enum NoticeKind { photo, request, accepted, reacted }

class Notice {
  Notice(this.kind, this.person, this.time, {this.shot, this.read = false});
  final NoticeKind kind;
  final int person;
  final String? shot;
  final DateTime time;
  bool read;
}

typedef Device = ({String name, DateTime time});
