import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import '../models/audio_stream.dart';
import '../models/playlist.dart';
import '../services/audio_player_service.dart';
import '../services/spotify_service.dart';
import '../services/spotify_auth_service.dart';
import '../services/lyrics_service.dart';

/// Auth Service Provider
final authServiceProvider = Provider<SpotifyAuthService>((ref) {
  return SpotifyAuthService();
});

/// Audio Player Service Provider
final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  return AudioPlayerService();
});

/// Spotify Service Provider
final spotifyServiceProvider = Provider<SpotifyService>((ref) {
  return SpotifyService();
});

/// Lyrics Service Provider
final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService();
});

/// User Authentication State Provider
final userAuthStateProvider = StreamProvider<bool>((ref) {
  final authService = ref.watch(authServiceProvider);
  // Emit periodic checks of auth state
  return Stream.periodic(const Duration(seconds: 1), (_) {
    return authService.isAuthenticated;
  }).distinct();
});

/// User Playlists Provider
final userPlaylistsProvider = FutureProvider<List<Playlist>>((ref) async {
  final service = ref.watch(spotifyServiceProvider);
  
  if (!service.isUserAuthenticated) {
    return [];
  }
  
  try {
    return await service.getUserPlaylists();
  } catch (e) {
    return [];
  }
});

/// User Liked Songs Provider
final userLikedSongsProvider = FutureProvider<List<Track>>((ref) async {
  final service = ref.watch(spotifyServiceProvider);
  
  if (!service.isUserAuthenticated) {
    return [];
  }
  
  try {
    return await service.getUserSavedTracks(limit: 50);
  } catch (e) {
    return [];
  }
});

/// User Top Tracks Provider
final userTopTracksProvider = FutureProvider.family<List<Track>, String>((ref, timeRange) async {
  final service = ref.watch(spotifyServiceProvider);
  
  if (!service.isUserAuthenticated) {
    return [];
  }
  
  try {
    return await service.getUserTopTracks(timeRange: timeRange, limit: 20);
  } catch (e) {
    return [];
  }
});

/// User Profile Provider
final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final service = ref.watch(spotifyServiceProvider);
  
  if (!service.isUserAuthenticated) {
    return null;
  }
  
  return await service.getUserProfile();
});

/// Playlist Tracks Provider
final playlistTracksProvider = FutureProvider.family<List<Track>, String>((ref, playlistId) async {
  final service = ref.watch(spotifyServiceProvider);
  return await service.getPlaylistTracks(playlistId);
});

/// Current Track Provider
final currentTrackProvider = StreamProvider<Track?>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  
  // Return stream that emits current track
  return Stream.periodic(const Duration(milliseconds: 500), (_) {
    return service.currentTrack;
  }).distinct();
});

/// Playback Position Provider
final playbackPositionProvider = StreamProvider<Duration>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.positionStream;
});

/// Playback Duration Provider
final playbackDurationProvider = StreamProvider<Duration?>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.durationStream;
});

/// Playing State Provider
final playingStateProvider = StreamProvider<bool>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.playingStream;
});

/// Player State Provider
final playerStateProvider = StreamProvider<PlayerState>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.playerStateStream;
});

/// Queue Provider
final queueProvider = StateProvider<List<Track>>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.queue;
});

/// Current Queue Index Provider
final currentQueueIndexProvider = StateProvider<int>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.currentIndex;
});

/// Search Results Provider
final searchResultsProvider = FutureProvider.family<List<Track>, String>((ref, query) async {
  if (query.isEmpty) return [];
  
  final service = ref.watch(spotifyServiceProvider);
  return await service.searchTracks(query);
});

/// Lyrics Provider
final lyricsProvider = FutureProvider.family<LyricsResult?, Track>((ref, track) async {
  final service = ref.watch(lyricsServiceProvider);
  return await service.searchLyrics(
    trackName: track.name,
    artistName: track.artistName,
    durationSeconds: track.durationMs ~/ 1000,
  );
});

/// Current Audio Stream Provider
final currentAudioStreamProvider = StateProvider<AudioStreamResult?>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.currentStream;
});

/// Shuffle Mode Provider
final shuffleModeProvider = StateProvider<bool>((ref) => false);

/// Repeat Mode Provider
final repeatModeProvider = StateProvider<LoopMode>((ref) => LoopMode.off);
