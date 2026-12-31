import 'package:material_ui/material_ui.dart';

import '../l10n/generated/strings.dart';

abstract final class InkTone {
  static const violet = Color(0xffa78bfa),
      pink = Color(0xfff472b6),
      deep = Color(0xff7c3aed),
      hot = Color(0xffdb2777),
      white = Color(0xfffafafa),
      ink = Color(0xff181124),
      night = Color(0xff0d0d12),
      panel = Color(0xff181820),
      raised = Color(0xff22222e),
      hover = Color(0xff292936),
      violetHover = Color(0xff8b5cf6),
      border = Color(0xff2e2e3a),
      muted = Color(0xff9292a3),
      sub = Color(0xffa1a1aa),
      paper = Color(0xfff8f7fc),
      wash = Color(0xfff1eff8),
      darkText = Color(0xff18181b),
      secondary = Color(0xff62626b),
      line = Color(0xffe9e7f0),
      ok = Color(0xff34d399),
      warning = Color(0xfffbbf24),
      error = Color(0xfff87171),
      info = Color(0xff60a5fa),
      lightHover = Color(0xff6d28d9);
  static const accent = LinearGradient(colors: [violet, pink]);
  static const shade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.black45,
      Colors.transparent,
      Colors.transparent,
      Colors.black54,
    ],
  );
}

abstract final class Space {
  static const xs = 4.0,
      sm = 8.0,
      md = 12.0,
      lg = 16.0,
      xl = 20.0,
      gutter = 24.0,
      section = 32.0,
      wide = 40.0,
      xxl = 48.0,
      hero = 64.0;
}

abstract final class CurvesUI {
  static const s = 8.0,
      m = 12.0,
      l = 16.0,
      xl = 24.0,
      photo = 32.0,
      pill = 999.0;
}

enum LayoutBand { small, mobile, tablet, desktop, wide }

LayoutBand band(double w) => w < 480
    ? LayoutBand.small
    : w < 768
    ? LayoutBand.mobile
    : w < 1024
    ? LayoutBand.tablet
    : w < 1440
    ? LayoutBand.desktop
    : LayoutBand.wide;

extension MomentContext on BuildContext {
  Strings get t => Strings.of(this);
  ColorScheme get c => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
  bool get vi => Localizations.localeOf(this).languageCode == 'vi';
  double get width => MediaQuery.sizeOf(this).width;
  bool get compact => width < 768;
  bool get dark => c.brightness == Brightness.dark;
  Duration motion([int ms = 210]) =>
      Duration(milliseconds: MediaQuery.disableAnimationsOf(this) ? 0 : ms);
}

ThemeData momentTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final main = dark ? InkTone.violet : InkTone.deep,
      fg = dark ? InkTone.white : InkTone.darkText;
  final colors = ColorScheme.fromSeed(seedColor: main, brightness: brightness)
      .copyWith(
        primary: main,
        onPrimary: dark ? InkTone.ink : InkTone.white,
        secondary: dark ? InkTone.pink : InkTone.hot,
        surface: dark ? InkTone.panel : Colors.white,
        surfaceContainer: dark ? InkTone.raised : InkTone.wash,
        surfaceContainerHighest: dark ? InkTone.hover : InkTone.line,
        onSurface: fg,
        onSurfaceVariant: dark ? InkTone.sub : InkTone.secondary,
        outlineVariant: dark ? InkTone.border : InkTone.line,
        error: dark ? InkTone.error : const Color(0xffb91c1c),
      );
  TextStyle style(double size, FontWeight w, [double spacing = 0]) => TextStyle(
    fontFamily: 'BeVietnamPro',
    fontSize: size,
    fontWeight: w,
    letterSpacing: spacing,
    height: 1.38,
    color: fg,
  );
  final text = TextTheme(
    displayLarge: style(54, FontWeight.w800, -2.4),
    displayMedium: style(38, FontWeight.w800, -1.5),
    headlineLarge: style(31, FontWeight.w700, -1.1),
    headlineMedium: style(26, FontWeight.w700, -.8),
    headlineSmall: style(21, FontWeight.w700, -.55),
    titleLarge: style(19, FontWeight.w700, -.4),
    titleMedium: style(16, FontWeight.w600, -.25),
    titleSmall: style(14, FontWeight.w600),
    bodyLarge: style(17, FontWeight.w400),
    bodyMedium: style(15, FontWeight.w400),
    bodySmall: style(
      13,
      FontWeight.w400,
    ).copyWith(color: colors.onSurfaceVariant),
    labelLarge: style(14, FontWeight.w600),
    labelMedium: style(12, FontWeight.w600),
  );
  OutlineInputBorder border(Color tone) => OutlineInputBorder(
    borderSide: BorderSide(color: tone),
    borderRadius: BorderRadius.circular(CurvesUI.l),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'BeVietnamPro',
    brightness: brightness,
    colorScheme: colors,
    textTheme: text,
    scaffoldBackgroundColor: dark ? InkTone.night : InkTone.paper,
    hoverColor: main.withValues(alpha: .09),
    focusColor: main.withValues(alpha: .26),
    dividerColor: colors.outlineVariant,
    splashFactory: InkRipple.splashFactory,
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        textStyle: text.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainer.withValues(alpha: .75),
      hintStyle: text.bodyMedium!.copyWith(color: colors.onSurfaceVariant),
      border: border(colors.outlineVariant),
      enabledBorder: border(colors.outlineVariant),
      focusedBorder: border(main),
      errorBorder: border(colors.error),
      errorMaxLines: 3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 450),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
