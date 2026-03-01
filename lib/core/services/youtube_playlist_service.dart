import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' hide Playlist;
import '../models/track.dart';
import '../models/playlist.dart';

/// YouTube Playlist Import Service
/// Imports playlists from YouTube/YouTube Music URLs
class YouTubePlaylistService {
  static final YouTubePlaylistService _instance = YouTubePlaylistService._internal();
  factory YouTubePlaylistService() => _instance;
  YouTubePlaylistService._internal();
  
  final YoutubeExplode _youtube = YoutubeExplode();
  
  /// Import playlist from YouTube URL
  /// Supports: youtube.com/playlist?list=..., music.youtube.com, youtu.be
  Future<Playlist?> importPlaylist(String url) async {
    try {
      if (kDebugMode) {
        print('Importing playlist from: $url');
      }
      
      // Extract playlist ID from URL
      final playlistId = _extractPlaylistId(url);
      if (playlistId == null) {
        throw Exception('Invalid YouTube playlist URL');
      }
      
      // Get playlist metadata
      final playlist = await _youtube.playlists.get(playlistId);
      
      if (kDebugMode) {
        print('Found playlist: ${playlist.title} (${playlist.videoCount} videos)');
      }
      
      // Get all videos in playlist
      final videos = await _youtube.playlists.getVideos(playlistId).toList();
      
      if (kDebugMode) {
        print('Loaded ${videos.length} videos');
      }
      
      // Convert to Track objects
      final tracks = videos.map((video) => _convertToTrack(video)).toList();
      
      // Create Playlist object
      final importedPlaylist = Playlist(
        id: playlistId,
        name: playlist.title,
        description: playlist.description,
        imageUrl: playlist.thumbnails.highResUrl,
        totalTracks: tracks.length,
        tracks: tracks,
        ownerId: 'youtube_import',
      );
      
      if (kDebugMode) {
        print('✅ Successfully imported playlist: ${playlist.title}');
      }
      
      return importedPlaylist;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error importing playlist: $e');
      }
      rethrow;
    }
  }
  
  /// Extract playlist ID from YouTube URL
  String? _extractPlaylistId(String url) {
    // Handle various YouTube URL formats
    final patterns = [
      RegExp(r'[?&]list=([a-zA-Z0-9_-]+)'),  // Standard format
      RegExp(r'youtube\.com/playlist\?list=([a-zA-Z0-9_-]+)'),
      RegExp(r'music\.youtube\.com/playlist\?list=([a-zA-Z0-9_-]+)'),
    ];
    
    for (final pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null && match.groupCount >= 1) {
        return match.group(1);
      }
    }
    
    // If it's just the playlist ID
    if (RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(url)) {
      return url;
    }
    
    return null;
  }
  
  /// Convert YouTube video to Track
  Track _convertToTrack(Video video) {
    // Try to parse artist and title from video title
    // Common formats: "Artist - Song", "Song by Artist", etc.
    String artist = video.author;
    String title = video.title;
    
    // Try to split "Artist - Song"
    if (title.contains(' - ')) {
      final parts = title.split(' - ');
      if (parts.length == 2) {
        artist = parts[0].trim();
        title = parts[1].trim();
      }
    }
    
    // Remove common suffixes
    title = title
        .replaceAll(RegExp(r'\s*\(Official.*\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*\[Official.*\]', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*Official Video', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*Official Audio', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*Lyric Video', caseSensitive: false), '')
        .trim();
    
    return Track(
      id: video.id.value,
      name: title,
      artistName: artist,
      artists: [artist],
      albumName: 'YouTube Import',
      albumArtUrl: video.thumbnails.highResUrl,
      durationMs: video.duration?.inMilliseconds ?? 0,
      uri: 'youtube:${video.id.value}',
      isLocal: false,
    );
  }
  
  /// Get video details for a single YouTube URL
  Future<Track?> importSingleVideo(String url) async {
    try {
      final videoId = VideoId(url);
      final video = await _youtube.videos.get(videoId);
      
      return _convertToTrack(video);
    } catch (e) {
      if (kDebugMode) {
        print('Error importing video: $e');
      }
      return null;
    }
  }
  
  /// Dispose resources
  void dispose() {
    _youtube.close();
  }
}
