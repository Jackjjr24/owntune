import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class AppConfig {
  static late String spotifyClientId;
  static late String spotifyClientSecret;
  static late String spotifyRedirectUri;
  
  // YouTube/Piped/Invidious instances
  // Note: Public instances may be unreliable - consider hosting your own
  static const List<String> pipedInstances = [
    'https://pipedapi.kavin.rocks',
    'https://api.piped.yt',
    'https://pipedapi.tokhmi.xyz',
    'https://api.piped.privacydev.net',
    'https://pipedapi-libre.kavin.rocks',
    'https://api-piped.mha.fi',
  ];
  
  static const List<String> invidiousInstances = [
    'https://yt.artemislena.eu',
    'https://inv.tux.pizza',
    'https://invidious.fdn.fr',
    'https://invidious.snopyta.org',
    'https://yewtu.be',
    'https://invidious.kavin.rocks',
  ];
  
  static Future<void> initialize() async {
    final box = await Hive.openBox('settings');
    
    // Spotify API credentials
    // Get your own credentials from https://developer.spotify.com/dashboard
    spotifyClientId = box.get(
      'spotify_client_id',
      defaultValue: 'YOUR_SPOTIFY_CLIENT_ID',
    );
    
    spotifyClientSecret = box.get(
      'spotify_client_secret',
      defaultValue: 'YOUR_SPOTIFY_CLIENT_SECRET',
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
