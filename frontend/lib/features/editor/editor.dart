import 'dart:ui' as ui;

import '../../app/shell.dart';
import '../../shared/ui.dart';
import 'crop.dart';

class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key});
  @override
  ConsumerState<EditorPage> createState() => _Edit();
}

class _Edit extends ConsumerState<EditorPage> {
  ui.Image? image;
  Crop crop = Crop();
  bool busy = false, error = false;
  @override
  void initState() {
    super.initState();
    final bytes = ref.read(vault).source;
    if (bytes != null) {
      decodePhoto(bytes).then(
        (value) {
          if (mounted) {
            setState(() => image = value);
          } else {
            value.dispose();
          }
        },
        onError: (_) {
          if (mounted) setState(() => error = true);
        },
      );
    }
  }

  @override
  void dispose() {
    image?.dispose();
    super.dispose();
  }

  Future<void> retake() async {
    if (!await confirm(
          context,
          context.t.discard,
          context.t.discardHint,
          action: context.t.retake,
        ) ||
        !mounted) {
      return;
    }
    ref.read(vault).discard();
    context.go('/camera');
  }

  Future<void> export() async {
    if (image == null || busy) return;
    setState(() => busy = true);
    try {
      final bytes = await crop.export(image!);
      if (!mounted) return;
      ref.read(vault).edited = bytes;
      context.go('/send');
    } catch (_) {
      if (mounted) toast(context, context.t.badImage);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final t = c.t;
    if (ref.watch(vault).source == null) return const MissingDraft();
    final side = (MediaQuery.sizeOf(c).height - 340).clamp(340.0, 610.0);
    return PageFrame(
      t.editPhoto,
      max: side + 64,
      back: retake,
      image == null
          ? error
                ? MomentEmptyState(
                    t.badImage,
                    action: MomentButton(t.retake, retake),
                  )
                : const AspectRatio(aspectRatio: 1, child: MomentSkeleton())
          : AbsorbPointer(
              absorbing: busy,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    label: t.dragCrop,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: LayoutBuilder(
                        builder: (c, b) => ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: GestureDetector(
                            onPanUpdate: (e) => setState(() {
                              crop.offset += e.delta / b.maxWidth;
                              crop.bound(image!);
                            }),
                            child: CustomPaint(painter: _Preview(image!, crop)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  gap(10),
                  Text(
                    t.dragCrop,
                    textAlign: TextAlign.center,
                    style: c.type.bodySmall,
                  ),
                  Row(
                    children: [
                      Icon(LucideIcons.zoomIn, size: 18, semanticLabel: t.zoom),
                      Expanded(
                        child: Slider(
                          min: 1,
                          max: 3,
                          value: crop.zoom,
                          onChanged: (v) => setState(() {
                            crop.zoom = v;
                            crop.bound(image!);
                          }),
                          semanticFormatterCallback: (v) =>
                              '${t.zoom} ${v.toStringAsFixed(1)}×',
                        ),
                      ),
                      Text(
                        '${crop.zoom.toStringAsFixed(1)}×',
                        style: c.type.bodySmall,
                      ),
                    ],
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      MomentChip(
                        t.rotate,
                        icon: LucideIcons.rotateCw,
                        tap: () => setState(() {
                          crop.turns = (crop.turns + 1) % 4;
                          crop.offset = Offset.zero;
                        }),
                      ),
                      MomentChip(
                        t.flip,
                        icon: LucideIcons.flipHorizontal2,
                        selected: crop.flipped,
                        tap: () => setState(() => crop.flipped = !crop.flipped),
                      ),
                      MomentChip(
                        t.original,
                        icon: LucideIcons.rotateCcw,
                        tap: () => setState(() => crop = Crop()),
                      ),
                    ],
                  ),
                  gap(20),
                  Row(
                    children: [
                      Expanded(
                        child: MomentButton(t.retake, retake, secondary: true),
                      ),
                      gap(12),
                      Expanded(
                        child: MomentButton(
                          t.next,
                          export,
                          icon: LucideIcons.arrowRight,
                          busy: busy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _Preview extends CustomPainter {
  _Preview(this.photo, this.crop);
  final ui.Image photo;
  final Crop crop;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    crop.paint(canvas, w, photo);
    final grid = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    for (final n in [w / 3, 2 * w / 3]) {
      canvas.drawLine(Offset(n, 0), Offset(n, w), grid);
      canvas.drawLine(Offset(0, n), Offset(w, n), grid);
    }
  }

  @override
  bool shouldRepaint(_Preview old) => true;
}

class MissingDraft extends StatelessWidget {
  const MissingDraft({super.key});
  @override
  Widget build(BuildContext c) => Center(
    child: SingleChildScrollView(
      child: MomentEmptyState(
        c.t.missingDraft,
        action: MomentButton(
          c.t.camera,
          () => c.go('/camera'),
          icon: LucideIcons.camera,
        ),
      ),
    ),
  );
}
