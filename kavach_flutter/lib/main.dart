// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'client.dart';
import 'screens/shell.dart';
import 'services/api_keys.dart';
import 'services/settings.dart';
import 'widgets/common.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Never a silent blank page: show a clear message instead.
  ErrorWidget.builder = (details) => Material(
    color: const Color(0xFFF2F7F5),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Something went wrong. Please reload the page.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
  await settings.load();
  await apiKeys.load();
  await initializeClient();
  runApp(const KavachApp());
}

/// Kavach Agent: pure AI phone-control agent.
/// Tabs: Home, Agent, Dyslexia Easy Reader, Settings.
class KavachApp extends StatelessWidget {
  const KavachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'Kavach Agent',
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final scale = (mq.textScaler.scale(1) * settings.fontScale).clamp(
            0.9,
            1.6,
          );
          return MediaQuery(
            data: mq.copyWith(textScaler: TextScaler.linear(scale)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        theme: ThemeData(
          useMaterial3: true,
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
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          fontFamily: 'Roboto',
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
