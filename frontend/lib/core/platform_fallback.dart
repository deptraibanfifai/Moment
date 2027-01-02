import 'dart:typed_data';

import 'package:flutter/widgets.dart';

bool get inSession => false;
void session(bool active) {}
void setup() {}
void locale(String name) {}
void online(void Function(bool) listener) {}
void drop(void Function(Uint8List?, String?)? listener) {}
Future<Uint8List?> pick({bool avatar = false}) async => null;
Widget video() => const SizedBox.shrink();
Future<String> start(bool front) async => 'unsupported';
void stop() {}
Future<bool> torch(bool active) async => false;
Future<Uint8List?> snapshot() async => null;
