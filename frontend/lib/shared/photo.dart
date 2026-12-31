import 'dart:typed_data';

import 'ui.dart';

class MomentImage extends StatelessWidget {
  const MomentImage({
    super.key,
    this.asset,
    this.bytes,
    this.pixels = 960,
    this.description,
  });
  final String? asset, description;
  final Uint8List? bytes;
  final int pixels;
  @override
  Widget build(BuildContext c) {
    final provider = bytes != null
        ? MemoryImage(bytes!) as ImageProvider
        : AssetImage(asset!);
    return Image(
      image: ResizeImage(
        provider,
        width: pixels,
        policy: ResizeImagePolicy.fit,
      ),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      semanticLabel: description,
      excludeFromSemantics: description == null,
      frameBuilder: (_, child, n, sync) =>
          n == null ? const MomentSkeleton() : child,
      errorBuilder: (_, _, _) => ColoredBox(
        color: c.c.surfaceContainer,
        child: Center(
          child: Icon(LucideIcons.imageOff, semanticLabel: c.t.badImage),
        ),
      ),
    );
  }
}

class MomentAvatar extends StatelessWidget {
  const MomentAvatar(
    this.person, {
    super.key,
    this.size = 46,
    this.selected = false,
    this.private = false,
    this.image,
  });
  final Person person;
  final double size;
  final bool selected, private;
  final Uint8List? image;
  @override
  Widget build(BuildContext c) => Semantics(
    label: person.name,
    child: AnimatedContainer(
      duration: c.motion(150),
      width: size,
      height: size,
      padding: EdgeInsets.all(selected ? 3 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: selected ? Border.all(color: c.c.primary, width: 2) : null,
      ),
      child: ClipOval(
        child: private
            ? ColoredBox(
                color: c.c.surfaceContainer,
                child: Center(
                  child: Text(
                    person.name.characters.first,
                    style: c.type.titleMedium!.copyWith(color: c.c.primary),
                  ),
                ),
              )
            : MomentImage(
                asset: person.avatar,
                bytes: image ?? person.picture,
                pixels: (size * 2).round(),
              ),
      ),
    ),
  );
}

class MomentAvatarStack extends StatelessWidget {
  const MomentAvatarStack(this.people, {super.key});
  final List<Person> people;
  @override
  Widget build(BuildContext c) => SizedBox(
    height: 38,
    width: people.isEmpty ? 0 : 12 + people.take(4).length * 26.0,
    child: Stack(
      children: [
        for (final (i, p) in people.take(4).indexed)
          Positioned(
            left: i * 26.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.c.surface,
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: MomentAvatar(p, size: 34),
              ),
            ),
          ),
      ],
    ),
  );
}

class MomentPhotoCard extends StatefulWidget {
  const MomentPhotoCard(
    this.shot, {
    super.key,
    this.radius = 16,
    this.pixels = 360,
    this.tap,
    this.overlay,
  });
  final Shot shot;
  final double radius;
  final int pixels;
  final VoidCallback? tap;
  final Widget? overlay;
  @override
  State<MomentPhotoCard> createState() => _PhotoState();
}

class _PhotoState extends State<MomentPhotoCard> {
  bool hover = false;
  @override
  Widget build(BuildContext c) {
    final s = widget.shot;
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedScale(
              scale: hover ? 1.045 : 1,
              duration: c.motion(240),
              child: MomentImage(
                asset: s.sample == null
                    ? null
                    : 'assets/photos/${s.sample}.webp',
                bytes: s.bytes,
                pixels: widget.pixels,
                description: s.text(c.vi).isEmpty ? c.t.photos : s.text(c.vi),
              ),
            ),
            ?widget.overlay,
            if (widget.tap != null)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onHover: (v) => setState(() => hover = v),
                  onTap: widget.tap,
                  child: Semantics(label: c.t.detail, button: true),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
