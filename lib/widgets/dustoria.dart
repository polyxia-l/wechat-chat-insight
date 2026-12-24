import 'dart:math' as math;
import 'package:flutter/material.dart';

abstract final class DustoriaColors {
  static const base = Color(0xff1b2133),
      secondary = Color(0xff334766),
      gutter = Color(0xff0f182b),
      surface = Color(0xff10192d),
      raised = Color(0xff202c45),
      text = Color(0xfff5f6fc),
      detail = Color(0xffd5dbea),
      muted = Color(0xffadb9d1),
      line = Color(0xff293148),
      gold = Color(0xffc9a97e),
      title = Color(0xfff9dab2),
      soft = Color(0xffe9d9c5),
      error = Color(0xffffaba5),
      success = Color(0xff89d8b5),
      selected = Color(0x1ff9dab2),
      hover = Color(0x0fffffff);
  static const nav = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xff1a2138), Color(0xff1b2640), Color(0xff26314f)],
  );
  static const sessions = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xff0e162a), Color(0xff19213a), Color(0xff202a43)],
  );
  static ThemeData theme() {
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    );
    const field = OutlineInputBorder(borderSide: BorderSide(color: line));
    final colors =
        ColorScheme.fromSeed(
          seedColor: gold,
          brightness: Brightness.dark,
        ).copyWith(
          surface: surface,
          onSurface: text,
          onSurfaceVariant: detail,
          primary: gold,
          onPrimary: surface,
          secondary: title,
          onSecondary: surface,
          primaryContainer: secondary,
          onPrimaryContainer: text,
          surfaceContainer: raised,
          surfaceContainerHighest: raised,
          outline: muted,
          outlineVariant: line,
          surfaceTint: Colors.transparent,
          error: error,
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: surface,
      fontFamily: 'HarmonyOS Sans SC',
      dividerColor: line,
      dividerTheme: const DividerThemeData(color: line),
      hoverColor: hover,
      focusColor: selected,
      splashFactory: NoSplash.splashFactory,
      iconTheme: const IconThemeData(color: Color(0xffe8ecf7), size: 22),
      dialogTheme: const DialogThemeData(
        backgroundColor: raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(color: raised, shape: shape),
      cardTheme: const CardThemeData(color: raised, elevation: 0, shape: shape),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: surface,
          minimumSize: const Size(64, 40),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(64, 40),
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: base,
        hintStyle: const TextStyle(color: muted),
        border: field,
        enabledBorder: field,
        focusedBorder: field.copyWith(
          borderSide: const BorderSide(color: title, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}

class DustoriaMark extends StatelessWidget {
  const DustoriaMark(this.width, {super.key});
  final double width;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/logo/dustoria.png',
    width: width * 250 / 216,
    height: width * 210 / 216,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.high,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => SizedBox(height: width),
  );
}

class Wordmark extends StatelessWidget {
  const Wordmark(this.size, {super.key});
  final double size;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text.rich(
      TextSpan(
        text: '忆尘',
        style: TextStyle(
          fontSize: size,
          fontFamily: 'SimSun',
          fontFamilyFallback: const ['Microsoft YaHei UI', 'HarmonyOS Sans SC'],
          height: 1.2,
          color: DustoriaColors.title,
          fontWeight: FontWeight.w400,
        ),
        children: const [
          TextSpan(
            text: ' · Dustoria',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontFamilyFallback: ['Times New Roman'],
            ),
          ),
        ],
      ),
    ),
  );
}

class NightSky extends StatelessWidget {
  const NightSky({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Image.asset(
      'assets/brand/desktop/night.png',
      fit: BoxFit.cover,
      alignment: Alignment.bottomCenter,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) =>
          const ColoredBox(color: DustoriaColors.surface),
    ),
  );
}

class DustoriaScene extends StatelessWidget {
  const DustoriaScene({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final s = math.min(c.maxWidth / 750, c.maxHeight / 692).clamp(.76, 1.18);
      return ColoredBox(
        color: DustoriaColors.surface,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const NightSky(),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x220b1329),
                    Color(0x5510192d),
                    Colors.transparent,
                  ],
                  stops: [0, .65, .93],
                ),
              ),
            ),
            Align(
              alignment: const Alignment(.04, -.1),
              child: TweenAnimationBuilder<double>(
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 160,
                ),
                tween: Tween(begin: 0, end: 1),
                builder: (_, v, child) => Opacity(opacity: v, child: child),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DustoriaMark(206 * s),
                        Wordmark((36 * s).clamp(28, 42)),
                        SizedBox(height: 20 * s),
                        SizedBox(
                          width: 350 * s,
                          height: 5,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                height: 1,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      DustoriaColors.gold,
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              Transform.rotate(
                                angle: math.pi / 4,
                                child: const ColoredBox(
                                  color: DustoriaColors.title,
                                  child: SizedBox.square(dimension: 4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 21 * s),
                        Text(
                          '让散落的对话，成为值得珍藏的记忆。',
                          style: TextStyle(
                            fontFamily: 'SimSun',
                            fontFamilyFallback: const ['Microsoft YaHei UI'],
                            fontSize: (18 * s).clamp(15, 21),
                            height: 1.5,
                            letterSpacing: .4,
                            color: DustoriaColors.soft,
                          ),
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
    },
  );
}
