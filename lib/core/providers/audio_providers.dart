import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import '../models/audio_stream.dart' as audio_stream;
import '../models/playlist.dart';
import '../services/audio_player_service.dart';
import '../services/lyrics_service.dart';
import '../services/local_music_service.dart';
import '../services/youtube_playlist_service.dart';
import '../services/playlist_manager_service.dart';

/// Audio Player Service Provider
final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  return AudioPlayerService();
});

/// Lyrics Service Provider
final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService();
});

/// YouTube Playlist Service Provider
final youtubePlaylistServiceProvider = Provider<YouTubePlaylistService>((ref) {
  return YouTubePlaylistService();
});

/// Playlist Manager Service Provider
final playlistManagerServiceProvider = Provider<PlaylistManagerService>((ref) {
  return PlaylistManagerService();
});

/// User Authentication State Provider (Always authenticated - no Spotify needed)
final userAuthStateProvider = StreamProvider<bool>((ref) {
  return Stream.value(true);
});

/// User Playlists Provider (YouTube Music playlists only)
final userPlaylistsProvider = FutureProvider<List<Playlist>>((ref) async {
  final playlistManager = ref.watch(playlistManagerServiceProvider);
  await playlistManager.initialize();
  return await playlistManager.getAllPlaylists();
});

/// Playlist Tracks Provider (Get tracks from stored playlist data)
final playlistTracksProvider = FutureProvider.family<List<Track>, String>((ref, playlistId) async {
  final playlistManager = ref.watch(playlistManagerServiceProvider);
  final playlist = await playlistManager.getPlaylist(playlistId);
  return playlist?.tracks ?? [];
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

/// Search Results Provider (YouTube search only)
final searchResultsProvider = FutureProvider.family<List<Track>, String>((ref, query) async {
  if (query.isEmpty) return [];
  
  // Search only in local tracks for now
  // TODO: Implement YouTube search if needed
  final hasPermission = await ref.watch(localMusicPermissionProvider.future);
  if (!hasPermission) {
    return [];
  }
  
  final localService = ref.watch(localMusicServiceProvider);
  return await localService.searchLocal(query);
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
final currentAudioStreamProvider = StateProvider<audio_stream.AudioStreamResult?>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.currentStream;
});

/// Shuffle Mode Provider
final shuffleModeProvider = StateProvider<bool>((ref) => false);

/// Repeat Mode Provider
final repeatModeProvider = StateProvider<LoopMode>((ref) => LoopMode.off);

/// Local Music Service Provider
final localMusicServiceProvider = Provider<LocalMusicService>((ref) {
  return LocalMusicService();
});

/// Local Music Permission State Provider
final localMusicPermissionProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(localMusicServiceProvider);
  return await service.checkPermission();
});

/// Local Tracks Provider
final localTracksProvider = FutureProvider<List<Track>>((ref) async {
  final service = ref.watch(localMusicServiceProvider);
  final hasPermission = await ref.watch(localMusicPermissionProvider.future);
  
  if (!hasPermission) {
    return [];
  }
  
  return await service.scanLocalMusic();
});

/// Combined Search Provider (Local only, no Spotify)
final combinedSearchProvider = FutureProvider.family<List<Track>, String>((ref, query) async {
  if (query.isEmpty) return [];
  
  // Only search local if permission granted
  final hasPermission = await ref.watch(localMusicPermissionProvider.future);
  if (!hasPermission) {
    return [];
  }
  
  final localService = ref.watch(localMusicServiceProvider);
  final localResults = await localService.searchLocal(query);
  
  return localResults;
});

/// Imported Playlists Provider (from YouTube Music)
final importedPlaylistsProvider = FutureProvider<List<Playlist>>((ref) async {
  final playlistManager = ref.watch(playlistManagerServiceProvider);
  await playlistManager.initialize();
  return await playlistManager.getAllPlaylists();
});

/// All Playlists Provider (YouTube Music only - no Spotify)
final allPlaylistsProvider = FutureProvider<List<Playlist>>((ref) async {
  final importedPlaylists = await ref.watch(importedPlaylistsProvider.future);
  return importedPlaylists;
});
