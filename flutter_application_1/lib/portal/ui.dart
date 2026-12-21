// Shared look for the study portal screens. Layout and sizes come from the
// Figma file "Project-Pitch"; colors, ink outlines, hard shadows and the
// drawn favela come from Pedro's comic sign-up (comic.dart), so every screen
// matches it. Three themes: Comic (gibi), Graffiti (grafite) and Night (noite).
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'account.dart' show myAvatar;
import 'comic.dart';

/// App-wide portal settings: language (PT or EN) and dark mode.
final ValueNotifier<bool> portalEnglish = ValueNotifier<bool>(false);
final ValueNotifier<bool> portalDark = ValueNotifier<bool>(false);

/// The comic theme for every screen. Night is the dark one, so [portalDark]
/// and this stay in step whichever one changes.
final ValueNotifier<ComicTheme> portalComic = _linkedComic();

ValueNotifier<ComicTheme> _linkedComic() {
  final comic = ValueNotifier<ComicTheme>(portalDark.value ? ComicTheme.noite : ComicTheme.gibi);
  comic.addListener(() => portalDark.value = comic.value == ComicTheme.noite);
  portalDark.addListener(() {
    if (portalDark.value != (comic.value == ComicTheme.noite)) {
      comic.value = portalDark.value ? ComicTheme.noite : ComicTheme.gibi;
    }
  });
  return comic;
}

/// Name of each theme on its button.
String comicThemeName(BuildContext context, ComicTheme t) => switch (t) {
  ComicTheme.gibi => context.tr('Gibi', 'Comic'),
  ComicTheme.grafite => context.tr('Grafite', 'Graffiti'),
  ComicTheme.noite => context.tr('Noite', 'Night'),
};

/// Name shown in the toolbar and used for the mascot. The Figma file says
/// "Passo Perto" and "Águia"; the team chose Augustos for both.
const String brandName = 'Augustos';

class Palette {
  const Palette({
    required this.dark,
    required this.bg,
    required this.primary,
    required this.onPrimary,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.mint,
    required this.mintText,
    required this.card,
    required this.border,
    required this.selectedBorder,
    required this.warn,
    required this.warnText,
    this.comic = ComicColors.gibi,
  });

  /// Pedro's comic colors: ink outline, sky, houses, the go button.
  final ComicColors comic;
  Color get ink => comic.ink;

  final bool dark;
  final Color bg, primary, onPrimary, text, muted;
  final Color accent; // purple fill for selected chips and progress
  final Color accentText; // purple used for eyebrows and labels
  final Color accentSoft; // light purple cards
  final Color mint, mintText, card, border, selectedBorder, warn, warnText;

  // Built from comic.dart: same panels, fields, ink and buttons as the
  // sign-up. The soft tints are our own, picked to keep text readable.
  static const light = Palette(
    dark: false,
    bg: Color(0xFFFFFDF3),
    primary: Color(0xFFD92D1F),
    onPrimary: Colors.white,
    text: Color(0xFF16130F),
    muted: Color(0xFF4D463B),
    accent: Color(0xFF2A9DF4),
    accentText: Color(0xFFB4231A),
    accentSoft: Color(0xFFFFF1B8),
    mint: Color(0xFFDDF7E8),
    mintText: Color(0xFF0B6B43),
    card: Colors.white,
    border: Color(0xFF16130F),
    selectedBorder: Color(0xFF16130F),
    warn: Color(0xFFFFE3CC),
    warnText: Color(0xFF8A3B00),
    comic: ComicColors.gibi,
  );

  static const graffiti = Palette(
    dark: false,
    bg: Colors.white,
    primary: Color(0xFF16130F),
    onPrimary: Color(0xFFC8FF3D),
    text: Color(0xFF16130F),
    muted: Color(0xFF4D463B),
    accent: Color(0xFF7B2FF7),
    accentText: Color(0xFFC2186B),
    accentSoft: Color(0xFFFFE0EF),
    mint: Color(0xFFD9FBF7),
    mintText: Color(0xFF006B61),
    card: Colors.white,
    border: Color(0xFF16130F),
    selectedBorder: Color(0xFF16130F),
    warn: Color(0xFFFFEBC2),
    warnText: Color(0xFF8A4B00),
    comic: ComicColors.grafite,
  );

  static const darkPalette = Palette(
    dark: true,
    bg: Color(0xFF251A4D),
    primary: Color(0xFFFFD23F),
    onPrimary: Color(0xFF16130F),
    text: Colors.white,
    muted: Color(0xFFCFC5F2),
    accent: Color(0xFFFF7AC6),
    accentText: Color(0xFFFFD23F),
    accentSoft: Color(0xFF3A2A75),
    mint: Color(0xFF1C3D45),
    mintText: Color(0xFF4EE6A8),
    card: Color(0xFF35276B),
    border: Color(0xFF0B0720),
    selectedBorder: Color(0xFF0B0720),
    warn: Color(0xFF4A2B3A),
    warnText: Color(0xFFFFC98A),
    comic: ComicColors.noite,
  );

  static Palette of(ComicTheme t) => switch (t) {
    ComicTheme.gibi => light,
    ComicTheme.grafite => graffiti,
    ComicTheme.noite => darkPalette,
  };
}

/// Gives every portal screen its palette and language.
class Portal extends InheritedWidget {
  const Portal({
    super.key,
    required this.palette,
    required this.en,
    required super.child,
  });

  final Palette palette;
  final bool en;

  static Portal of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Portal>()!;

  @override
  bool updateShouldNotify(Portal old) => old.palette != palette || old.en != en;
}

/// Wraps a portal page so it rebuilds when language or theme change.
class PortalScope extends StatelessWidget {
  const PortalScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ComicTheme>(
    valueListenable: portalComic,
    builder: (_, theme, _) => ValueListenableBuilder<bool>(
      valueListenable: portalEnglish,
      builder: (_, en, _) => Portal(
        palette: Palette.of(theme),
        en: en,
        child: child,
      ),
    ),
  );
}

extension PortalContext on BuildContext {
  Palette get pal => Portal.of(this).palette;
  bool get en => Portal.of(this).en;

  /// Picks the Portuguese or English copy.
  String tr(String pt, String english) => en ? english : pt;
}

void pushPortal(BuildContext context, Widget page, {RouteSettings? settings}) =>
    Navigator.of(context)
        .push(MaterialPageRoute(settings: settings, builder: (_) => PortalScope(child: page)));

/// Route name of a main page (the student or parent home) pushed on top of another.
const homeRoute = 'home';

/// Back to the main page: the nearest home under this screen, or the first one.
void goHome(BuildContext context) =>
    Navigator.of(context).popUntil((r) => r.isFirst || r.settings.name == homeRoute);

void portalNote(BuildContext context, String pt, String en) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(context.tr(pt, en))));
}

// ---------------------------------------------------------------- text

TextStyle ts(
  double size,
  double height,
  FontWeight w,
  Color c, {
  double spacing = 0,
}) => TextStyle(
  fontFamily: 'Roboto',
  fontSize: size,
  height: height / size,
  fontWeight: w,
  color: c,
  letterSpacing: spacing,
);

const xb = FontWeight.w800,
    b = FontWeight.w700,
    sb = FontWeight.w600,
    md = FontWeight.w500;

// ---------------------------------------------------------------- icons

/// Dark frames use the same icons with these color swaps.
class _DarkIcons extends ColorMapper {
  const _DarkIcons();
  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    switch (color.toARGB32()) {
      case 0xFF456058:
        return const Color(0xFFB1C7BB);
      case 0xFF1F6148:
        return const Color(0xFFA0DFBD);
      case 0xFF795013:
        return const Color(0xFFF2C98A);
      case 0xFF5A4688:
        return attributeName == 'fill'
            ? const Color(0xFF624E90)
            : const Color(0xFFD8C4FF);
    }
    return color;
  }
}

/// A Figma SVG asset at its own size.
class Fig extends StatelessWidget {
  const Fig(this.file, this.size, {super.key, this.recolor = true});
  final String file;
  final double size;
  final bool recolor;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/figma/$file',
    width: size,
    height: size,
    colorMapper: recolor && context.pal.dark ? const _DarkIcons() : null,
  );
}

/// Asset file names, named after their Figma layers.
abstract final class Ic {
  static const star = '2a637d2ba325d14c.svg';
  static const moon = '1e1891c5e8bce262.svg';
  static const sun = 'ccc014d6fd864002.svg';
  static const backMint = '809a4d991c071b4d.svg'; // student and parent screens
  static const backDark = '23ef442ec3a2ba4d.svg'; // lessons and check-ins
  static const eagleHome = '8d1e6711192a5dc4.svg'; // 102
  static const eagleParent = 'd2e5549d2dd7b55b.svg'; // 91
  static const eagleRoadmap = 'c2b3295be04d4e47.svg'; // 92
  static const eagleCheckin = 'ecfc3ba2e29ecc2e.svg'; // 87
  static const arrow = 'b028fa9bfa6758d5.svg'; // 17, on primary
  static const arrowPurple = 'b751e4a5512c934d.svg'; // 15
  static const right14 = 'e75ab835e3430995.svg';
  static const right16 = 'ba9cf594b2bd215d.svg';
  static const rightParent = '768f8e281d223751.svg'; // 16
  static const right13 = 'f702436708bf001c.svg';
  static const route = 'c2dad33104511aa6.svg'; // 18
  static const routeMint = 'ef4de327571c1586.svg'; // 17
  static const signal = '7b9c33ce6d4a816b.svg'; // 18
  static const signalMint = '247cb208d56c7f09.svg'; // 17
  static const signal16 = '49a45f12c36d5d30.svg';
  static const list19 = 'dfd560b7fb04a89f.svg';
  static const listMint = '1f41c869ab7c9d4e.svg'; // 17
  static const book19 = '9adbe9dcfad359fc.svg';
  static const bookWarn = '96e2993d8762d56e.svg'; // 15
  static const bookParent = 'ccfc405f7cb088ca.svg'; // 16
  static const bookMint = '7575cd52d4d394ee.svg'; // 17
  static const bookRoadmap = '69b28124e051f2a9.svg'; // 18
  static const bookLesson = 'c16f0de1478dbaa0.svg'; // 17
  static const users = '137c681563b7d94a.svg';
  static const ellipseOn14 = 'a774f1e749777806.svg';
  static const ellipseOff14 = '14cd50816a686a76.svg';
  static const ellipseOn15 = '006e4014c3b1dcfe.svg';
  static const ellipseOff15 = 'ab205695a0ea3cc5.svg';
  static const starSmall = '3bee2b0b262a5499.svg'; // 15
  static const bookmark = '5e17b52af1c56fe8.svg';
  static const trend = '10ffe8c7132ebe04.svg'; // 16
  static const trendButton = 'd146c9c868c300ff.svg'; // 17
  static const lock = 'd9e40a2ea127e1e5.svg';
  static const clockButton = '6e7e6d55bde4b4e3.svg'; // 17
  static const clockField = 'ade2f92b9af4e201.svg'; // 16
  static const clockMint = '2d0d29203f7a6274.svg'; // 17, secondary button
  static const clockNote = 'a53bd5ca9e284a98.svg'; // 15
  static const check = '62d550b8f67de264.svg'; // 15
  static const check16 = 'c538952b5a2be89a.svg';
  static const info = '089242f6da826e86.svg'; // 16, warning tile
  static const infoNote = '226630b763dbd83b.svg'; // 15
  static const math = 'b15756b3fe78c896.svg'; // 18
  static const mathLesson = '482e49e35021b850.svg'; // 17
  static const science = 'e8960cac776d7867.svg'; // 18
  static const scienceButton = '972a26d3e8c79934.svg'; // 17
  static const scienceLesson = '62e4ab45e8c7c666.svg'; // 17
  static const play = 'b6c800d2b619e5db.svg';
  static const file = '035b94d53f24ce63.svg';
  static const skip = '7ee149c0148976e5.svg';
}

// ---------------------------------------------------------------- layout

/// Pedro's drawn favela (sky, clouds, kites, hillside) behind every screen.
/// Drawn in code, so it costs no mobile data. Text sits on a comic panel or
/// a card, never straight on the scene.
class FavelaBackground extends StatelessWidget {
  const FavelaBackground({super.key, required this.child, this.dark = false});
  final Widget child;

  /// Kept for older callers; the theme now comes from [portalComic].
  final bool dark;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ComicTheme>(
    valueListenable: portalComic,
    builder: (_, t, _) => ComicScene(colors: ComicColors.of(t), child: child),
  );
}

/// The panel color behind page content.
Color sheetColor(Palette p) => p.comic.panel;

/// A comic panel: thick ink outline and a hard shadow, like the sign-up card.
BoxDecoration comicPanel(Palette p, {Color? fill, double radius = 18, double shadow = 5}) =>
    BoxDecoration(
      color: fill ?? p.comic.panel,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: p.ink, width: 4),
      boxShadow: [BoxShadow(color: p.ink, offset: Offset(shadow, shadow))],
    );

BoxDecoration _sheet(Palette p) => comicPanel(p);

/// Toolbar, scrolling content and pinned bottom actions, as in every frame.
class PortalPage extends StatelessWidget {
  const PortalPage({
    super.key,
    required this.children,
    this.actions = const [],
    this.home = false,
    this.darkBack = false,
    this.gap = 15,
  });

  final List<Widget> children;
  final List<Widget> actions;

  /// Home screens show the star brand mark instead of a back button.
  final bool home;

  /// Lessons and check-ins use the dark green back button.
  final bool darkBack;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return FavelaBackground(
      dark: p.dark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _Toolbar(home: home, darkBack: darkBack),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(6, 2, 10, 10),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                    decoration: _sheet(p),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < children.length; i++) ...[
                          if (i > 0) SizedBox(height: gap),
                          children[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // In the bottom bar, so messages (snack bars) show above the buttons.
        bottomNavigationBar: actions.isEmpty
            ? null
            : Padding(
                // Lifts the buttons above the phone keyboard while typing.
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          actions[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.home, required this.darkBack});
  final bool home, darkBack;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final Widget mark;
    if (home) {
      mark = _Box(color: p.comic.pick, child: const Icon(Icons.star_rounded, size: 20, color: Color(0xFF16130F)));
    } else {
      mark = Tap(
        key: const Key('portal-back'),
        label: context.tr('Voltar', 'Back'),
        onTap: () => Navigator.of(context).maybePop(),
        child: _Box(
          color: p.card,
          child: Icon(Icons.arrow_back_rounded, size: 20, color: p.text),
        ),
      );
    }
    final next = ComicTheme.values[(portalComic.value.index + 1) % ComicTheme.values.length];
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 10, 8),
      child: Row(
        children: [
          mark,
          const SizedBox(width: 9),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: OutlinedTitle(brandName.toUpperCase(), ink: p.ink),
            ),
          ),
          const SizedBox(width: 8),
          const _LanguageToggle(),
          const SizedBox(width: 8),
          Tap(
            key: const Key('portal-theme'),
            label: context.tr('Tema: ${comicThemeName(context, portalComic.value)}. Mudar para ${comicThemeName(context, next)}',
                'Theme: ${comicThemeName(context, portalComic.value)}. Switch to ${comicThemeName(context, next)}'),
            onTap: () => portalComic.value = next,
            child: ExcludeSemantics(
              child: Container(
                height: 38,
                constraints: const BoxConstraints(maxWidth: 116),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: comicPanel(p, fill: p.comic.pick, radius: 12, shadow: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.palette_rounded, size: 18, color: Color(0xFF16130F)),
                      const SizedBox(width: 5),
                      Text(
                        context.tr('Mudar cores', 'Change colors'),
                        style: ts(12, 16, xb, const Color(0xFF16130F)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    alignment: Alignment.center,
    decoration: comicPanel(context.pal, fill: color, radius: 12, shadow: 3),
    child: child,
  );
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget pill(String label, bool on, bool english) => Tap(
      key: Key('portal-lang-$label'),
      label: label,
      selected: on,
      onTap: () => portalEnglish.value = english,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        decoration: BoxDecoration(
          color: on ? p.comic.pick : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label, style: ts(11, 14, xb, on ? const Color(0xFF16130F) : p.text)),
      ),
    );
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: comicPanel(p, fill: p.card, radius: 12, shadow: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          pill('PT', !context.en, false),
          const SizedBox(width: 2),
          pill('EN', context.en, true),
        ],
      ),
    );
  }
}

/// A tappable area with a button label for screen readers.
class Tap extends StatelessWidget {
  const Tap({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
  });
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    selected: selected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: child,
      ),
    ),
  );
}

// ---------------------------------------------------------------- pieces

/// Eyebrow, big title and subtitle. With [eagle] it becomes the purple hero.
class PageIntro extends StatelessWidget {
  const PageIntro({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.eagle,
    this.eagleSize = 0,
    this.avatar,
    this.titleSize = 27,
    this.heroPadding = 13,
    this.heroRadius = 19,
    this.heroGap = 8,
  });

  final String eyebrow, title, subtitle;
  final String? eagle;

  /// Overrides the signed-up user's avatar, which otherwise replaces the eagle.
  final Widget? avatar;
  final double eagleSize, titleSize, heroPadding, heroRadius, heroGap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow, style: ts(10, 13, xb, p.accentText)),
        const SizedBox(height: 4),
        Text(
          title,
          style: ts(titleSize, 29, xb, p.text, spacing: -0.04 * titleSize),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: ts(12, 17, md, p.muted)),
      ],
    );
    if (eagle == null) {
      return Padding(padding: const EdgeInsets.all(2), child: copy);
    }
    return Container(
      padding: EdgeInsets.all(heroPadding),
      decoration: comicPanel(p, fill: p.accentSoft, radius: heroRadius, shadow: 4),
      child: Row(
        children: [
          Expanded(child: copy),
          SizedBox(width: heroGap),
          // The character picked at sign-up; the eagle only before there is one.
          avatar ?? myAvatar(eagleSize) ?? Fig(eagle!, eagleSize, recolor: false),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.size = 15});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: ts(size + 2, size == 14 ? 21 : 22, xb, context.pal.text));
}

/// A column with fixed gaps.
class Gap extends StatelessWidget {
  const Gap(this.gap, this.children, {super.key});
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(height: gap),
        children[i],
      ],
    ],
  );
}

BoxDecoration cardBox(
  Palette p,
  double radius, {
  bool selected = false,
  Color? color,
}) => BoxDecoration(
  color: color ?? (selected ? p.accentSoft : p.card),
  borderRadius: BorderRadius.circular(radius + 2),
  border: Border.all(color: p.ink, width: selected ? 4 : 3),
  boxShadow: [BoxShadow(color: p.ink, offset: Offset(selected ? 4 : 3, selected ? 4 : 3))],
);

/// Icon tile, title, subtitle and chevron.
class ListCard extends StatelessWidget {
  const ListCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.iconSize = 20,
    this.tile = 42,
    this.tileColor,
    this.radius = 15,
    this.padding = 15,
    this.gap = 13,
    this.copyGap = 4,
    this.eyebrow,
    this.eyebrowColor,
    this.trailing,
    this.titleSize = 15,
    this.subtitleSize = 12.5,
    this.chevron = Ic.right14,
    this.chevronSize = 14,
  });

  final String icon, title, subtitle;
  final VoidCallback? onTap;
  final double iconSize,
      tile,
      radius,
      padding,
      gap,
      copyGap,
      titleSize,
      subtitleSize,
      chevronSize;
  final Color? tileColor, eyebrowColor;
  final String? eyebrow, chevron;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tap(
      label: title,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: cardBox(p, radius),
        child: Row(
          children: [
            Container(
              width: tile,
              height: tile,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tileColor ?? p.accentSoft,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: p.ink, width: 2.5),
              ),
              child: Fig(icon, iconSize),
            ),
            SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow != null) ...[
                    Text(
                      eyebrow!,
                      style: ts(9, 12, xb, eyebrowColor ?? p.accentText),
                    ),
                    SizedBox(height: copyGap),
                  ],
                  Text(
                    title,
                    style: ts(titleSize, titleSize == 12 ? 16 : titleSize + 5, b, p.text),
                  ),
                  SizedBox(height: copyGap),
                  Text(
                    subtitle,
                    style: ts(
                      subtitleSize,
                      subtitleSize == 10 ? 13 : subtitleSize + 5,
                      md,
                      p.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[SizedBox(width: gap), trailing!],
            if (chevron != null) ...[
              SizedBox(width: gap),
              Fig(chevron!, chevronSize),
            ],
          ],
        ),
      ),
    );
  }
}

/// Selectable chip. Selected is solid purple.
class PChip extends StatelessWidget {
  const PChip(
    this.label, {
    super.key,
    required this.selected,
    this.onTap,
    this.small = false,
  });
  final String label;
  final bool selected, small;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tap(
      label: label,
      selected: selected,
      onTap: onTap,
      child: Container(
        padding: small
            ? const EdgeInsets.symmetric(horizontal: 9, vertical: 6)
            : const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.comic.pick : p.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.ink, width: 3),
          boxShadow: [BoxShadow(color: p.ink, offset: Offset(selected ? 1 : 3, selected ? 1 : 3))],
        ),
        child: Text(
          label,
          style: small
              ? ts(10, 13, xb, p.comic.onChoice(selected))
              : ts(12, 15, xb, p.comic.onChoice(selected)),
        ),
      ),
    );
  }
}

/// A row of single-choice chips.
class ChipRow<T> extends StatelessWidget {
  const ChipRow({
    super.key,
    required this.options,
    required this.value,
    required this.label,
    required this.onChanged,
    this.gap = 5,
  });

  final List<T> options;
  final T value;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  final double gap;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: gap + 3,
    runSpacing: gap + 4,
    children: [
      for (final o in options)
        PChip(label(o), selected: o == value, onTap: () => onChanged(o)),
    ],
  );
}

/// Bottom action button in comic style: the go color when primary, and it
/// sinks into its shadow while pressed, like the sign-up buttons.
class PButton extends StatefulWidget {
  const PButton(
    this.label, {
    super.key,
    required this.icon,
    this.onTap,
    this.primary = true,
    this.vertical = 12,
  });
  final String label, icon;
  final VoidCallback? onTap;
  final bool primary;
  final double vertical;

  @override
  State<PButton> createState() => _PButtonState();
}

class _PButtonState extends State<PButton> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final off = widget.onTap == null;
    final fill = widget.primary ? p.comic.go : p.card;
    final text = widget.primary ? p.comic.goText : p.text;
    return Listener(
      onPointerDown: (_) => setState(() => down = !off),
      onPointerUp: (_) => setState(() => down = false),
      onPointerCancel: (_) => setState(() => down = false),
      child: Tap(
        label: widget.label,
        onTap: widget.onTap,
        child: Opacity(
          opacity: off ? .55 : 1,
          child: AnimatedContainer(
            duration: comicTime(context, 80),
            transform: Matrix4.translationValues(down ? 4 : 0, down ? 4 : 0, 0),
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: widget.vertical + 2),
            decoration: comicPanel(p, fill: fill, radius: 16, shadow: down ? 0 : 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.primary ? widget.label.toUpperCase() : widget.label,
                    style: ts(widget.primary ? 15 : 14, 19, xb, text),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 20, color: text),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mint or warning banner with a small icon.
class Note extends StatelessWidget {
  const Note(
    this.text, {
    super.key,
    required this.icon,
    this.warn = false,
    this.small = false,
    this.weight = sb,
  });
  final String text, icon;
  final bool warn, small;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: EdgeInsets.all(small ? 8 : 9),
      decoration: BoxDecoration(
        color: warn ? p.warn : p.mint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.ink, width: 2.5),
      ),
      child: Row(
        children: [
          Fig(icon, 15),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: small
                  ? ts(10, 13, weight, p.mintText)
                  : ts(11, 15, weight, warn ? p.warnText : p.mintText),
            ),
          ),
        ],
      ),
    );
  }
}

/// Segmented progress bar.
class Segments extends StatelessWidget {
  const Segments({
    super.key,
    required this.total,
    required this.done,
    this.gap = 4,
    this.radius = 4,
    this.rest,
  });
  final int total, done;
  final double gap, radius;
  final Color? rest;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                color: i < done ? p.comic.done : (rest ?? p.card),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: p.ink, width: 2.5),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// White field with a small label above a value, and an icon at the end.
class FieldCard extends StatelessWidget {
  const FieldCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });
  final String label, value, icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Tap(
      label: '$label: $value',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: cardBox(p, 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: ts(10, 13, md, p.muted)),
                  const SizedBox(height: 2),
                  Text(value, style: ts(13, 17, b, p.text)),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Fig(icon, 16),
          ],
        ),
      ),
    );
  }
}

/// Inline row: label on the left, bold value and chevron on the right.
class LevelRow extends StatelessWidget {
  const LevelRow({
    super.key,
    required this.label,
    required this.value,
    this.padding = 9,
    this.radius = 11,
  });
  final String label, value;
  final double padding, radius;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: cardBox(p, radius),
      child: Row(
        children: [
          Expanded(child: Text(label, style: ts(11, 15, md, p.muted))),
          const SizedBox(width: 8),
          Text(value, style: ts(12, 16, b, p.text)),
          const SizedBox(width: 8),
          const Fig(Ic.right14, 14),
        ],
      ),
    );
  }
}

/// Purple tile with a big number and a small label.
class Metric extends StatelessWidget {
  const Metric(
    this.value,
    this.label, {
    super.key,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
  });
  final String value, label;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: padding,
      decoration: comicPanel(p, fill: p.accentSoft, radius: 12, shadow: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: ts(18, 24, xb, p.text)),
          const SizedBox(height: 2),
          Text(label, style: ts(10, 13, md, p.accentText)),
        ],
      ),
    );
  }
}

/// Purple or mint info card: small eyebrow and a line or two.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.eyebrow,
    required this.children,
    this.mint = false,
    this.padding = 10,
    this.radius = 12,
    this.gap = 5,
  });
  final String eyebrow;
  final List<Widget> children;
  final bool mint;
  final double padding, radius, gap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: comicPanel(p, fill: mint ? p.mint : p.accentSoft, radius: radius, shadow: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow, style: ts(9, 12, xb, mint ? p.mintText : p.accentText)),
          for (final c in children) ...[SizedBox(height: gap), c],
        ],
      ),
    );
  }
}

/// Answer option with a radio circle.
class RadioCard extends StatelessWidget {
  const RadioCard({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.size = 15,
    this.radius = 12,
    this.padding = const EdgeInsets.all(9),
    this.gap = 9,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final double size, radius, gap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final on = size == 14 ? Ic.ellipseOn14 : Ic.ellipseOn15;
    final off = size == 14 ? Ic.ellipseOff14 : Ic.ellipseOff15;
    return Tap(
      label: title,
      selected: selected,
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: cardBox(p, radius, selected: selected),
        child: Row(
          children: [
            Fig(selected ? on : off, size),
            SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(13, 17, b, p.text)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: ts(11, 15, md, p.muted)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small rounded status label.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.warn = false});
  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: warn ? p.warn : p.mint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.ink, width: 2),
      ),
      child: Text(text, style: ts(9, 12, xb, warn ? p.warnText : p.mintText)),
    );
  }
}

/// Copies a link so people can open it in their own browser.
Future<void> copyLink(BuildContext context, String url) async {
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    portalNote(
      context,
      'Link copiado. Cole no navegador.',
      'Link copied. Paste it in your browser.',
    );
  }
}
