import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uni_links/uni_links.dart';
import 'core/app.dart';
import 'core/config/app_config.dart';
import 'core/services/spotify_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive for local storage
  await Hive.initFlutter();
  
  // Open boxes for caching
  await Hive.openBox('settings');
  await Hive.openBox('cache');
  await Hive.openBox('downloads');
  await Hive.openBox('auth');
  
  // Load app configuration
  await AppConfig.initialize();
  
  runApp(
    const ProviderScope(
      child: OwnTuneApp(),
    ),
  );
}

/// Global function to handle deep links for OAuth callback
Future<void> handleDeepLink(Uri uri) async {
  if (uri.scheme == 'owntune' && uri.host == 'callback') {
    final authService = SpotifyAuthService();
    await authService.handleCallback(uri);
  }
}
