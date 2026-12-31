import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

Future<ui.Image> decodePhoto(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    if (codec.frameCount != 1) throw const FormatException();
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

class Crop {
  int turns = 0;
  bool flipped = false;
  double zoom = 1;
  Offset offset = Offset.zero;
  void bound(ui.Image image) {
    final short = math.min(image.width, image.height);
    final width = (turns.isEven ? image.width : image.height) * zoom / short;
    final height = (turns.isEven ? image.height : image.width) * zoom / short;
    offset = Offset(
      offset.dx.clamp((1 - width) / 2, (width - 1) / 2),
      offset.dy.clamp((1 - height) / 2, (height - 1) / 2),
    );
  }

  void paint(Canvas canvas, double size, ui.Image image) {
    final scale = size * zoom / math.min(image.width, image.height);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size, size));
    canvas.translate(size * (.5 + offset.dx), size * (.5 + offset.dy));
    canvas.scale(flipped ? -scale : scale, scale);
    canvas.rotate(turns * math.pi / 2);
    canvas.drawImage(
      image,
      Offset(-image.width / 2, -image.height / 2),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  Future<Uint8List> export(ui.Image image) async {
    final edge = math.min(
      1600,
      math.max(1, (math.min(image.width, image.height) / zoom).floor()),
    );
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), edge.toDouble(), image);
    final picture = recorder.endRecording();
    try {
      final result = await picture.toImage(edge, edge);
      try {
        final bytes = await result.toByteData(format: ui.ImageByteFormat.png);
        if (bytes == null || bytes.lengthInBytes > 10 * 1024 * 1024) {
          throw const FormatException();
        }
        return bytes.buffer.asUint8List(
          bytes.offsetInBytes,
          bytes.lengthInBytes,
        );
      } finally {
        result.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}
