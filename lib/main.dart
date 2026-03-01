import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/app.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive for local storage
  await Hive.initFlutter();
  
  // Open boxes for caching
  await Hive.openBox('settings');
  await Hive.openBox('cache');
  await Hive.openBox('downloads');
  await Hive.openBox('auth');
  await Hive.openBox<Map>('playlists');  // For imported playlists
  
  // Load app configuration
  await AppConfig.initialize();
  
  runApp(
    const ProviderScope(
      child: OwnTuneApp(),
    ),
  );
}
