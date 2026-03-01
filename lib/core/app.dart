import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/library/presentation/screens/library_screen.dart';
import '../shared/theme/app_theme.dart';

class OwnTuneApp extends ConsumerStatefulWidget {
  const OwnTuneApp({super.key});

  @override
  ConsumerState<OwnTuneApp> createState() => _OwnTuneAppState();
}

class _OwnTuneAppState extends ConsumerState<OwnTuneApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'OwnTune',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const SplashScreen(),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/splash': (context) => const SplashScreen(),
        '/library': (context) => const LibraryScreen(),
      },
    );
  }
}
