import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

void setup() => usePathUrlStrategy();
void locale(String name) {
  web.document.documentElement?.setAttribute('lang', name);
}

bool get inSession {
  try {
    return web.window.sessionStorage.getItem('moment.demo') == 'active';
  } catch (_) {
    return false;
  }
}

void session(bool active) {
  try {
    if (active) {
      web.window.sessionStorage.setItem('moment.demo', 'active');
    } else {
      web.window.sessionStorage.removeItem('moment.demo');
    }
  } catch (_) {
    /* Browsers can disallow per-tab storage. */
  }
}

@JS('momentMedia.start')
external JSPromise<JSString> _start(bool front);
@JS('momentMedia.stop')
external void stop();
@JS('momentMedia.torch')
external JSPromise<JSBoolean> _torch(bool active);
@JS('momentMedia.attach')
external void _attach(web.HTMLVideoElement element);
@JS('momentMedia.snapshot')
external JSPromise<JSUint8Array> _snapshot();
@JS('momentMedia.pick')
external JSPromise<JSUint8Array?> _pick(bool avatar);
@JS('momentMedia.online')
external void _online(JSFunction listener);
@JS('momentMedia.drop')
external void _drop(JSFunction? listener);
void online(void Function(bool) listener) => _online(listener.toJS);
void drop(void Function(Uint8List?, String?)? listener) {
  _drop(
    listener == null
        ? null
        : ((JSUint8Array? data, JSString? error) => listener(
            data?.toDart,
            error?.toDart,
          )).toJS,
  );
}

Future<String> start(bool front) async => (await _start(front).toDart).toDart;
Future<bool> torch(bool active) async => (await _torch(active).toDart).toDart;
Future<Uint8List?> snapshot() async => (await _snapshot().toDart).toDart;
Future<Uint8List?> pick({bool avatar = false}) async =>
    (await _pick(avatar).toDart)?.toDart;
Widget video() => HtmlElementView.fromTagName(
  tagName: 'video',
  onElementCreated: (element) => _attach(element as web.HTMLVideoElement),
);
