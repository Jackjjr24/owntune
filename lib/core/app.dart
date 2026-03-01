import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uni_links/uni_links.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/library/presentation/screens/library_screen.dart';
import '../shared/theme/app_theme.dart';
import '../main.dart' show handleDeepLink;

class OwnTuneApp extends ConsumerStatefulWidget {
  const OwnTuneApp({super.key});

  @override
  ConsumerState<OwnTuneApp> createState() => _OwnTuneAppState();
}

class _OwnTuneAppState extends ConsumerState<OwnTuneApp> {
  StreamSubscription? _deepLinkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _deepLinkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initDeepLinks() async {
    try {
      // Handle initial deep link if app was launched from a link
      final initialUri = await getInitialUri();
      if (initialUri != null) {
        await handleDeepLink(initialUri);
      }

      // Listen for deep links while app is running
      _deepLinkSubscription = uriLinkStream.listen(
        (Uri? uri) {
          if (uri != null) {
            handleDeepLink(uri);
          }
        },
        onError: (err) {
          debugPrint('Deep link error: $err');
        },
      );
    } catch (e) {
      debugPrint('Failed to initialize deep links: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OwnTune',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const SplashScreen(),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/library': (context) => const LibraryScreen(),
      },
    );
  }
}
