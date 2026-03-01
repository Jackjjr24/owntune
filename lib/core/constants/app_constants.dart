class AppConstants {
  // App Info
  static const String appName = 'OwnTune';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'Your Music, Your Way - Stream ad-free';
  
  // API Endpoints
  static const String spotifyApiBase = 'https://api.spotify.com/v1';
  static const String spotifyAuthUrl = 'https://accounts.spotify.com/api/token';
  static const String lrcLibApiBase = 'https://lrclib.net/api';
  
  // Storage Keys
  static const String settingsBox = 'settings';
  static const String cacheBox = 'cache';
  static const String downloadsBox = 'downloads';
  
  // Settings Keys
  static const String spotifyClientIdKey = 'spotify_client_id';
  static const String spotifyClientSecretKey = 'spotify_client_secret';
  static const String spotifyRedirectUriKey = 'spotify_redirect_uri';
  static const String audioQualityKey = 'audio_quality';
  static const String themeColorKey = 'theme_color';
  static const String enableLyricsKey = 'enable_lyrics';
  
  // Default Values
  static const int defaultSearchLimit = 20;
  static const int defaultRecommendationsLimit = 20;
  static const double defaultVolume = 0.8;
  
  // UI Constants
  static const double playerArtSize = 350;
  static const double miniPlayerHeight = 70;
  static const double bottomNavHeight = 60;
  
  // Animation Durations
  static const Duration defaultAnimationDuration = Duration(milliseconds: 300);
  static const Duration splashScreenDuration = Duration(seconds: 3);
  
  // Cache Durations
  static const Duration spotifyTokenCacheDuration = Duration(hours: 1);
  static const Duration searchCacheDuration = Duration(minutes: 30);
  static const Duration lyricsCacheDuration = Duration(days: 7);
  
  // Audio Quality
  static const int lowQualityBitrate = 96;
  static const int mediumQualityBitrate = 128;
  static const int highQualityBitrate = 192;
  
  // Error Messages
  static const String networkErrorMessage = 'No internet connection';
  static const String spotifyAuthErrorMessage = 'Failed to authenticate with Spotify';
  static const String audioStreamErrorMessage = 'Could not find audio stream';
  static const String lyricsNotFoundMessage = 'Lyrics not available';
  static const String downloadErrorMessage = 'Failed to download track';
  
  // Success Messages
  static const String downloadSuccessMessage = 'Track downloaded successfully';
  static const String addedToQueueMessage = 'Added to queue';
  static const String playlistCreatedMessage = 'Playlist created';
  
  // Regex Patterns
  static final RegExp specialCharsRegex = RegExp(r'[^\w\s]');
  static final RegExp urlRegex = RegExp(
    r'https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)',
  );
  
  // Social Links (for About screen)
  static const String githubUrl = 'https://github.com/yourusername/owntune';
  static const String issuesUrl = 'https://github.com/yourusername/owntune/issues';
  static const String licenseUrl = 'https://github.com/yourusername/owntune/blob/main/LICENSE';
  
  // Feature Flags
  static const bool enableDownloads = true;
  static const bool enableLyrics = true;
  static const bool enableRecommendations = true;
  static const bool enablePlaylists = true;
  
  // Piped Instances (Fallback sources)
  static const List<String> pipedInstances = [
    'https://pipedapi.kavin.rocks',
    'https://pipedapi-libre.kavin.rocks',
    'https://api-piped.mha.fi',
  ];
  
  // Invidious Instances (Fallback sources)
  static const List<String> invidiousInstances = [
    'https://invidious.snopyta.org',
    'https://yewtu.be',
    'https://invidious.kavin.rocks',
  ];
}
