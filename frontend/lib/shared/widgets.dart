import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import 'ui.dart';

Widget gap([double size = Space.lg]) => SizedBox(width: size, height: size);
String stamp(BuildContext c, DateTime time, {bool full = false}) {
  final diff = DateTime.now().difference(time);
  if (!full) {
    if (diff.inMinutes < 1) return c.t.justNow;
    if (diff.inHours < 1) return c.t.minutes(diff.inMinutes);
    if (diff.inHours < 24) return c.t.hours(diff.inHours);
  }
  final date = DateFormat.MMMd(c.vi ? 'vi' : 'en').format(time);
  return full
      ? '$date · ${DateFormat.jm(c.vi ? 'vi' : 'en').format(time)}'
      : date;
}

String groupDay(BuildContext c, DateTime d) {
  final now = DateTime.now();
  if (DateUtils.isSameDay(d, now)) return c.t.today;
  if (DateUtils.isSameDay(d, DateTime(now.year, now.month, now.day - 1))) {
    return c.t.yesterday;
  }
  return DateFormat.yMMMd(c.vi ? 'vi' : 'en').format(d);
}

class MomentLogo extends StatelessWidget {
  const MomentLogo({super.key, this.size = 38, this.word = true});
  final double size;
  final bool word;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SvgPicture.asset(
        'assets/brand/mark.svg',
        width: size,
        height: size,
        semanticsLabel: word ? null : context.t.brand,
      ),
      if (word) ...[
        gap(10),
        Text(
          context.t.brand,
          style: context.type.headlineMedium!.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: size * .67,
            letterSpacing: -1.3,
          ),
        ),
      ],
    ],
  );
}

class MomentButton extends StatefulWidget {
  const MomentButton(
    this.label,
    this.tap, {
    super.key,
    this.icon,
    this.secondary = false,
    this.busy = false,
    this.danger = false,
    this.compact = false,
  });
  final String label;
  final VoidCallback? tap;
  final IconData? icon;
  final bool secondary, busy, danger, compact;
  @override
  State<MomentButton> createState() => _ButtonState();
}

class _ButtonState extends State<MomentButton> {
  bool down = false;
  @override
  Widget build(BuildContext c) {
    final w = widget;
    final enabled = w.tap != null && !w.busy;
    final color = w.secondary
        ? c.c.onSurface
        : w.danger
        ? c.c.onError
        : InkTone.ink;
    return Listener(
      onPointerDown: (_) {
        if (enabled) setState(() => down = true);
      },
      onPointerUp: (_) => setState(() => down = false),
      onPointerCancel: (_) => setState(() => down = false),
      child: AnimatedScale(
        scale: down ? 0.975 : 1,
        duration: c.motion(130),
        child: AnimatedOpacity(
          duration: c.motion(160),
          opacity: enabled || w.busy ? 1 : .48,
          child: Material(
            color: w.danger
                ? c.c.error
                : w.secondary
                ? c.c.surfaceContainer
                : InkTone.violet,
            borderRadius: BorderRadius.circular(CurvesUI.l),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: BoxDecoration(
                gradient: w.secondary || w.danger ? null : InkTone.accent,
              ),
              child: TextButton(
                onPressed: enabled ? w.tap : null,
                style: TextButton.styleFrom(
                  foregroundColor: color,
                  overlayColor: color,
                  shape: const RoundedRectangleBorder(),
                  padding: EdgeInsets.symmetric(
                    horizontal: w.compact ? 13 : 20,
                    vertical: w.compact ? 11 : 15,
                  ),
                  minimumSize: Size(44, w.compact ? 44 : 54),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (w.busy || w.icon != null) ...[
                      w.busy
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                color: color,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              w.icon,
                              size: w.compact ? 17 : 20,
                              color: color,
                            ),
                      gap(9),
                    ],
                    Flexible(
                      child: Text(
                        w.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: w.compact ? 13 : 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MomentIconButton extends StatelessWidget {
  const MomentIconButton(
    this.icon,
    this.label,
    this.action, {
    super.key,
    this.active = false,
    this.overlay = false,
    this.size = 21,
    this.plain = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? action;
  final bool active, overlay, plain;
  final double size;
  @override
  Widget build(BuildContext c) => IconButton(
    tooltip: label,
    onPressed: action,
    icon: Icon(icon, size: size),
    style: IconButton.styleFrom(
      minimumSize: const Size.square(44),
      foregroundColor: active
          ? c.c.primary
          : overlay
          ? Colors.white
          : c.c.onSurface,
      backgroundColor: plain
          ? Colors.transparent
          : overlay
          ? Colors.black45
          : active
          ? c.c.primary.withValues(alpha: .18)
          : c.c.surfaceContainer,
    ),
  );
}

class MomentCard extends StatelessWidget {
  const MomentCard(this.child, {super.key, this.padding = 20});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext c) => Material(
    color: c.c.surface,
    borderRadius: BorderRadius.circular(CurvesUI.xl),
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class MomentChip extends StatelessWidget {
  const MomentChip(
    this.label, {
    super.key,
    this.tap,
    this.selected = false,
    this.icon,
  });
  final String label;
  final VoidCallback? tap;
  final bool selected;
  final IconData? icon;
  @override
  Widget build(BuildContext c) {
    final tone = selected ? c.c.primary : c.c.onSurfaceVariant;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? tone.withValues(alpha: .16) : c.c.surfaceContainer,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            constraints: BoxConstraints(minHeight: tap == null ? 30 : 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: tone),
                  gap(6),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: c.type.titleSmall!.copyWith(color: tone),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MomentBadge extends StatelessWidget {
  const MomentBadge(this.child, this.count, {super.key});
  final Widget child;
  final int count;
  @override
  Widget build(BuildContext c) => Badge.count(
    isLabelVisible: count > 0,
    count: count,
    backgroundColor: InkTone.hot,
    textColor: Colors.white,
    child: child,
  );
}

class MomentTextField extends StatelessWidget {
  const MomentTextField(
    this.label,
    this.controller, {
    super.key,
    this.icon,
    this.validate,
    this.hide = false,
    this.suffix,
    this.action,
    this.max,
    this.keyboard,
    this.lines = 1,
  });
  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final String? Function(String?)? validate;
  final bool hide;
  final Widget? suffix;
  final VoidCallback? action;
  final int? max;
  final TextInputType? keyboard;
  final int lines;
  @override
  Widget build(BuildContext c) => TextFormField(
    controller: controller,
    validator: validate,
    obscureText: hide,
    autocorrect: false,
    enableSuggestions: !hide,
    maxLength: max,
    maxLines: lines,
    keyboardType: keyboard,
    textInputAction: lines > 1
        ? TextInputAction.newline
        : action == null
        ? TextInputAction.next
        : TextInputAction.done,
    onFieldSubmitted: action == null ? null : (_) => action!(),
    style: c.type.bodyMedium,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: icon == null ? null : Icon(icon, size: 19),
      suffixIcon: suffix,
    ),
  );
}

class MomentPasswordField extends StatefulWidget {
  const MomentPasswordField(
    this.label,
    this.controller,
    this.validate, {
    super.key,
    this.action,
  });
  final String label;
  final TextEditingController controller;
  final String? Function(String?) validate;
  final VoidCallback? action;
  @override
  State<MomentPasswordField> createState() => _Pass();
}

class _Pass extends State<MomentPasswordField> {
  bool hidden = true;
  @override
  Widget build(BuildContext c) => MomentTextField(
    widget.label,
    widget.controller,
    icon: LucideIcons.lockKeyhole,
    validate: widget.validate,
    action: widget.action,
    hide: hidden,
    suffix: MomentIconButton(
      hidden ? LucideIcons.eye : LucideIcons.eyeOff,
      hidden ? c.t.showPass : c.t.hidePass,
      () => setState(() => hidden = !hidden),
      plain: true,
      size: 18,
    ),
  );
}

class MomentSearchBar extends StatelessWidget {
  const MomentSearchBar(
    this.change, {
    super.key,
    this.exact = false,
    this.controller,
  });
  final ValueChanged<String> change;
  final bool exact;
  final TextEditingController? controller;
  @override
  Widget build(BuildContext c) => TextField(
    controller: controller,
    onChanged: change,
    autocorrect: false,
    style: c.type.bodyMedium,
    decoration: InputDecoration(
      prefixIcon: const Icon(LucideIcons.search, size: 20),
      hintText: exact ? c.t.exact : c.t.search,
    ),
  );
}

void toast(BuildContext c, String message) {
  final messenger = ScaffoldMessenger.of(c);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      width: c.width > 600 ? 380 : null,
      content: Text(message),
      showCloseIcon: true,
      duration: const Duration(seconds: 3),
    ),
  );
}

Future<bool> confirm(
  BuildContext c,
  String title,
  String message, {
  String? action,
}) async =>
    await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(title, style: c.type.headlineSmall),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(c.t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action ?? title, style: TextStyle(color: c.c.error)),
          ),
        ],
      ),
    ) ??
    false;
Future<T?> sheet<T>(BuildContext c, Widget content) => showModalBottomSheet<T>(
  context: c,
  useSafeArea: true,
  showDragHandle: true,
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: 520),
  builder: (ctx) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.viewInsetsOf(ctx).bottom,
      ),
      child: content,
    ),
  ),
);

class MomentEmptyState extends StatelessWidget {
  const MomentEmptyState(
    this.label, {
    super.key,
    this.icon = LucideIcons.images,
    this.action,
  });
  final String label;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 38, color: c.c.primary),
        gap(),
        Text(label, textAlign: TextAlign.center, style: c.type.titleMedium),
        if (action != null) ...[gap(), action!],
      ],
    ),
  );
}

class Problem extends StatelessWidget {
  const Problem(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext c) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(LucideIcons.circleAlert, color: c.c.error, size: 18),
          gap(8),
          Expanded(
            child: Text(
              message,
              style: c.type.bodySmall!.copyWith(color: c.c.error),
            ),
          ),
        ],
      ),
    ),
  );
}

class MomentSkeleton extends StatelessWidget {
  const MomentSkeleton({super.key});
  @override
  Widget build(BuildContext c) => TweenAnimationBuilder<double>(
    duration: c.motion(320),
    tween: Tween(begin: -1, end: 1),
    builder: (_, v, child) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(v - 1, 0),
          end: Alignment(v + 1, 0),
          colors: [c.c.surface, c.c.surfaceContainer, c.c.surface],
        ),
      ),
    ),
  );
}

class MomentThemeSwitcher extends ConsumerWidget {
  const MomentThemeSwitcher({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) => MomentIconButton(
    c.dark ? LucideIcons.sun : LucideIcons.moon,
    c.t.appearance,
    () => ref
        .read(preferences)
        .changeTheme(c.dark ? ThemeMode.light : ThemeMode.dark),
    plain: true,
  );
}

class MomentLanguageSelector extends ConsumerWidget {
  const MomentLanguageSelector({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) => PopupMenuButton<String>(
    tooltip: c.t.language,
    initialValue: c.vi ? 'vi' : 'en',
    onSelected: ref.read(preferences).changeLanguage,
    itemBuilder: (_) => [
      PopupMenuItem(value: 'vi', child: Text(c.t.vi)),
      PopupMenuItem(value: 'en', child: Text(c.t.en)),
    ],
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      height: 44,
      decoration: BoxDecoration(
        border: Border.all(color: c.c.outlineVariant),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.globe, size: 17),
          gap(7),
          Text(c.vi ? 'VI' : 'EN', style: c.type.titleSmall),
          gap(5),
          const Icon(LucideIcons.chevronDown, size: 14),
        ],
      ),
    ),
  );
}
