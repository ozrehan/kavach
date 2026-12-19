// material.dart is deprecated in Flutter 3.50 in favour of the
// material_ui package; kept until that package is stable for all targets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'client.dart';
import 'screens/shell.dart';
import 'services/settings.dart';
import 'widgets/common.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await settings.load();
  await initializeClient();
  runApp(const KavachApp());
}

class KavachApp extends StatelessWidget {
  const KavachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'Kavach',
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          // One central text scaler: system font size x in-app setting
          // x mode boost (elder/easy read bigger), clamped so layouts
          // never clip on small phones.
          final mq = MediaQuery.of(context);
          final modeBoost = settings.mode == 'elder'
              ? 1.15
              : settings.mode == 'easy'
              ? 1.1
              : 1.0;
          final scale = (mq.textScaler.scale(1) *
                  settings.fontScale *
                  modeBoost)
              .clamp(0.9, 1.6);
          return MediaQuery(
            data: mq.copyWith(textScaler: TextScaler.linear(scale)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        theme: ThemeData(
          useMaterial3: true,
          // One family everywhere; Android falls back to Noto for
          // Devanagari/Telugu glyphs Roboto lacks.
          fontFamily: 'Roboto',
          fontFamilyFallback: const [
            'Noto Sans Devanagari',
            'Noto Sans Telugu',
            'sans-serif',
          ],
          colorScheme: ColorScheme.fromSeed(
            seedColor: KavachColors.teal,
            primary: KavachColors.teal,
            secondary: KavachColors.navy2,
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: KavachColors.bg,
          textTheme: TextTheme(
            displaySmall: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: KavachColors.ink,
              height: 1.15,
              letterSpacing: -0.3,
            ),
            headlineMedium: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: KavachColors.ink,
              height: 1.2,
              letterSpacing: -0.2,
            ),
            headlineSmall: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: KavachColors.ink,
              height: 1.25,
            ),
            titleLarge: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: KavachColors.ink,
              height: 1.3,
            ),
            titleMedium: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: KavachColors.ink,
              height: 1.35,
            ),
            titleSmall: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: KavachColors.ink,
              height: 1.4,
            ),
            bodyLarge: TextStyle(
              fontSize: 18,
              color: KavachColors.ink,
              height: settings.mode == 'easy'
                  ? settings.lineSpacing
                  : 1.45,
              letterSpacing: settings.mode == 'easy' ? 0.6 : 0.1,
              wordSpacing: settings.mode == 'easy' ? 2.5 : 0,
            ),
            bodyMedium: TextStyle(
              fontSize: 16,
              color: KavachColors.muted,
              height: settings.mode == 'easy'
                  ? settings.lineSpacing
                  : 1.45,
              letterSpacing: settings.mode == 'easy' ? 0.5 : 0.1,
              wordSpacing: settings.mode == 'easy' ? 2.0 : 0,
            ),
            bodySmall: const TextStyle(
              fontSize: 14,
              color: KavachColors.muted,
              height: 1.4,
            ),
            labelLarge: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
            labelMedium: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
            labelSmall: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.3,
              letterSpacing: 0.3,
            ),
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: KavachColors.mint),
            ),
            margin: const EdgeInsets.symmetric(vertical: 6),
          ),
          chipTheme: ChipThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            side: const BorderSide(color: KavachColors.mint),
            selectedColor: KavachColors.navy,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              color: KavachColors.ink,
            ),
            secondaryLabelStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            checkmarkColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: KavachColors.mint),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: KavachColors.mint),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(
                color: KavachColors.teal,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.all(18),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: KavachColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          segmentedButtonTheme: SegmentedButtonThemeData(
            style: SegmentedButton.styleFrom(
              backgroundColor: Colors.white,
              selectedBackgroundColor: KavachColors.navy,
              selectedForegroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          sliderTheme: const SliderThemeData(
            activeTrackColor: KavachColors.teal,
            thumbColor: KavachColors.navy,
            overlayColor: KavachColors.mint,
          ),
          switchTheme: SwitchThemeData(
            thumbColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected)
                  ? Colors.white
                  : KavachColors.muted,
            ),
            trackColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected)
                  ? KavachColors.teal
                  : KavachColors.mint,
            ),
          ),
          listTileTheme: const ListTileThemeData(
            iconColor: KavachColors.teal,
            titleTextStyle: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: KavachColors.ink,
            ),
            subtitleTextStyle: TextStyle(
              fontSize: 15,
              color: KavachColors.muted,
            ),
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: KavachColors.mint,
            elevation: 8,
            shadowColor: KavachColors.navy.withValues(alpha: 0.15),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (s) => TextStyle(
                fontSize: 13,
                fontWeight: s.contains(WidgetState.selected)
                    ? FontWeight.w800
                    : FontWeight.w600,
                color: s.contains(WidgetState.selected)
                    ? KavachColors.navy
                    : KavachColors.muted,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (s) => IconThemeData(
                color: s.contains(WidgetState.selected)
                    ? KavachColors.teal
                    : KavachColors.muted,
                size: 27,
              ),
            ),
          ),
        ),
        darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
          colorScheme: ColorScheme.fromSeed(
            seedColor: KavachColors.tealBright,
            brightness: Brightness.dark,
          ),
        ),
        themeMode: settings.highContrast ? ThemeMode.dark : ThemeMode.light,
        home: const KavachShell(),
      ),
    );
  }
}
