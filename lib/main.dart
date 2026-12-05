import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/home_page.dart';
import 'pages/public_portal_page.dart';
import 'pages/welcome_page.dart';

const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://ddldegnsupfeqfzbjjcr.supabase.co',
);

const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: '',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep decoded images bounded on phones/tablets to reduce memory pressure
  // while scrolling through image-heavy library pages.
  final imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = 120;
  imageCache.maximumSizeBytes = 64 << 20;

  final cleanUrl = supabaseUrl.trim();
  final cleanKey = supabasePublishableKey.trim();

  if (!cleanUrl.startsWith('https://') ||
      cleanKey.isEmpty ||
      !cleanKey.startsWith('sb_publishable_') ||
      !cleanKey.codeUnits.every((c) => c >= 33 && c <= 126)) {
    runApp(const ConfigErrorApp());
    return;
  }

  await Supabase.initialize(
    url: cleanUrl,
    publishableKey: cleanKey,
  );

  runApp(const NongChikLibraryApp());
}

class NongChikLibraryApp extends StatelessWidget {
  const NongChikLibraryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nongchik Learn Hub | คลังความรู้และแหล่งเรียนรู้อำเภอหนองจิก',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Prompt',
        textTheme: ThemeData.light().textTheme.copyWith(
          displayLarge: ThemeData.light().textTheme.displayLarge?.copyWith(fontFamily: 'Kanit'),
          displayMedium: ThemeData.light().textTheme.displayMedium?.copyWith(fontFamily: 'Kanit'),
          displaySmall: ThemeData.light().textTheme.displaySmall?.copyWith(fontFamily: 'Kanit'),
          headlineLarge: ThemeData.light().textTheme.headlineLarge?.copyWith(fontFamily: 'Kanit'),
          headlineMedium: ThemeData.light().textTheme.headlineMedium?.copyWith(fontFamily: 'Kanit'),
          headlineSmall: ThemeData.light().textTheme.headlineSmall?.copyWith(fontFamily: 'Kanit'),
          titleLarge: ThemeData.light().textTheme.titleLarge?.copyWith(fontFamily: 'Kanit'),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB68B2D),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFF071B38),
        dividerColor: const Color(0xFFD8B75A),
        progressIndicatorTheme: const ProgressIndicatorThemeData(color: Color(0xFFD8B75A)),
        listTileTheme: const ListTileThemeData(iconColor: Color(0xFFD8B75A)),
        tabBarTheme: const TabBarThemeData(labelColor: Color(0xFFFFE7A3), unselectedLabelColor: Color(0xFFB9CBE2), indicatorColor: Color(0xFFD8B75A)),
        visualDensity: VisualDensity.adaptivePlatformDensity,
        splashFactory: InkRipple.splashFactory,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF082653),
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 1,
          centerTitle: false,
          titleTextStyle: TextStyle(fontFamily: 'Prompt', fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shadowColor: Color(0x22304760),
          surfaceTintColor: Color(0xFFEAF3FF),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
            side: BorderSide(color: Color(0xFFD8B75A), width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFB9CBE2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFB9CBE2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFD8B75A), width: 2),
          ),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: Color(0xFFD8B75A)),
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFB68B2D),
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
            elevation: 1,
            shadowColor: Color(0x33D8B75A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF123C70),
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            side: const BorderSide(color: Color(0xFFD8B75A), width: 1.4),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF123C70),
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF123C70), textStyle: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(foregroundColor: const Color(0xFFB68B2D)),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFFB68B2D),
          foregroundColor: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))),
        ),
        dialogTheme: DialogThemeData(
          elevation: 12,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
        ),
      ),
      // Shared public links must be resolved before the login/home routing.
      // This lets recipients open a shared record or category directly,
      // without being sent to the public landing page or login screen first.
      home: (Uri.base.queryParameters['share_table']?.isNotEmpty ?? false)
          ? const PublicShareLandingPage()
          : Supabase.instance.client.auth.currentSession == null
              ? const WelcomePage()
              : const HomePage(),
    );
  }
}

class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'กรุณาใส่ SUPABASE_URL และ SUPABASE_PUBLISHABLE_KEY ก่อนใช้งาน',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20),
            ),
          ),
        ),
      ),
    );
  }
}
