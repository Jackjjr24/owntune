import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class AppConfig {
  static late String spotifyClientId;
  static late String spotifyClientSecret;
  static late String spotifyRedirectUri;
  
  // YouTube/Piped/Invidious instances
  static const List<String> pipedInstances = [
    'https://pipedapi.kavin.rocks',
    'https://pipedapi-libre.kavin.rocks',
    'https://api-piped.mha.fi',
  ];
  
  static const List<String> invidiousInstances = [
    'https://invidious.snopyta.org',
    'https://yewtu.be',
    'https://invidious.kavin.rocks',
  ];
  
  static Future<void> initialize() async {
    final box = await Hive.openBox('settings');
    
    // Spotify API credentials
    spotifyClientId = box.get(
      'spotify_client_id',
      defaultValue: 'd7e1ab7f09fe4fb7aa285dfe893e9b77',
    );
    
    spotifyClientSecret = box.get(
      'spotify_client_secret',
      defaultValue: 'e94433a200ce431bb9ab5f41b4db971e',
    );
    
    spotifyRedirectUri = box.get(
      'spotify_redirect_uri',
      defaultValue: 'owntune://callback',
    );
    
    if (kDebugMode) {
      print('AppConfig initialized');
    }
  }
  
  static Future<void> setSpotifyCredentials({
    required String clientId,
    required String clientSecret,
    String? redirectUri,
  }) async {
    final box = await Hive.openBox('settings');
    
    spotifyClientId = clientId;
    spotifyClientSecret = clientSecret;
    if (redirectUri != null) {
      spotifyRedirectUri = redirectUri;
    }
    
    await box.put('spotify_client_id', clientId);
    await box.put('spotify_client_secret', clientSecret);
    if (redirectUri != null) {
      await box.put('spotify_redirect_uri', redirectUri);
    }
  }
}
