import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/track.dart';
import '../models/audio_stream.dart';
import '../config/app_config.dart';

/// YouTube Audio Provider - Handles searching and extracting audio streams
/// This is the core component that takes Spotify track metadata and finds
/// the corresponding audio on YouTube/Piped/Invidious
class YouTubeAudioProvider {
  static final YouTubeAudioProvider _instance = YouTubeAudioProvider._internal();
  factory YouTubeAudioProvider() => _instance;
  YouTubeAudioProvider._internal();
  
  final YoutubeExplode _youtube = YoutubeExplode();
  final Dio _dio = Dio();
  AudioSource _currentSource = AudioSource.youtube;
  
  /// Get audio stream URL for a Spotify track
  /// This is the main method that orchestrates the search and extraction
  Future<AudioStreamResult?> getAudioStream(Track track) async {
    if (kDebugMode) {
      print('Searching audio for: ${track.searchQuery}');
    }
    
    try {
      // Try YouTube first (now with working proxy for 403 issues)
      if (kDebugMode) {
        print('🔍 Trying YouTube...');
      }
      final result = await _searchYouTube(track);
      if (result != null) {
        _currentSource = AudioSource.youtube;
        if (kDebugMode) {
          print('✓ Using YouTube stream');
        }
        return result;
      }
      
      // Fallback to Piped
      if (kDebugMode) {
        print('YouTube failed, trying Piped instances...');
      }
      final pipedResult = await _searchPiped(track);
      if (pipedResult != null) {
        _currentSource = AudioSource.piped;
        if (kDebugMode) {
          print('✓ Using Piped stream');
        }
        return pipedResult;
      }
      
      // Last resort: Invidious
      if (kDebugMode) {
        print('Piped failed, trying Invidious...');
      }
      final invidiousResult = await _searchInvidious(track);
      if (invidiousResult != null) {
        _currentSource = AudioSource.invidious;
        if (kDebugMode) {
          print('✓ Using Invidious stream');
        }
        return invidiousResult;
      }
      
      if (kDebugMode) {
        print('All audio sources failed for: ${track.name}');
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting audio stream: $e');
      }
      return null;
    }
  }
  
  /// Search YouTube and extract audio stream using youtube_explode_dart
  Future<AudioStreamResult?> _searchYouTube(Track track) async {
    try {
      // Build search query with track name and artist
      final query = _buildSearchQuery(track);
      
      if (kDebugMode) {
        print('🔍 Searching YouTube for: $query');
      }
      
      // Search YouTube
      final searchResults = await _youtube.search.search(query);
      
      if (searchResults.isEmpty) {
        if (kDebugMode) {
          print('⚠️  No YouTube search results found');
        }
        return null;
      }
      
      if (kDebugMode) {
        print('📋 Found ${searchResults.length} results');
      }
      
      // Find the best match using fuzzy matching
      final bestMatch = _findBestMatch(searchResults, track);
      
      if (bestMatch == null) {
        if (kDebugMode) {
          print('⚠️  No suitable match found');
        }
        return null;
      }
      
      if (kDebugMode) {
        print('✓ Best match: ${bestMatch.title} by ${bestMatch.author}');
        print('  Video ID: ${bestMatch.id}');
      }
      
      // Get the video manifest
      if (kDebugMode) {
        print('⏳ Fetching video manifest...');
      }
      
      final manifest = await _youtube.videos.streamsClient.getManifest(bestMatch.id);
      
      if (kDebugMode) {
        print('✓ Manifest received');
        print('  Audio streams: ${manifest.audioOnly.length}');
      }
      
      // Get audio-only stream (prefer highest quality)
      final audioStream = manifest.audioOnly
          .where((s) => s.codec.mimeType.contains('audio'))
          .reduce((a, b) => a.bitrate.kiloBitsPerSecond > b.bitrate.kiloBitsPerSecond ? a : b);
      
      if (kDebugMode) {
        print('🎵 Selected audio stream:');
        print('  Bitrate: ${audioStream.bitrate.kiloBitsPerSecond} kbps');
        print('  Codec: ${audioStream.codec.mimeType}');
        print('  Size: ${(audioStream.size.totalBytes / 1024 / 1024).toStringAsFixed(2)} MB');
      }
      
      return AudioStreamResult(
        url: audioStream.url.toString(),
        title: bestMatch.title,
        author: bestMatch.author,
        durationSeconds: bestMatch.duration?.inSeconds ?? 0,
        thumbnailUrl: bestMatch.thumbnails.highResUrl,
        quality: _getQualityFromBitrate(audioStream.bitrate.kiloBitsPerSecond.toInt()),
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ YouTube search error: $e');
        print('Stack trace: $stackTrace');
        
        if (e.toString().contains('VideoUnavailableException')) {
          print('⚠️  Video is unavailable (may be private, deleted, or age-restricted)');
        } else if (e.toString().contains('VideoRequiresPurchaseException')) {
          print('⚠️  Video requires purchase');
        }
      }
      return null;
    }
  }
  
  /// Search Piped instance for audio
  Future<AudioStreamResult?> _searchPiped(Track track) async {
    for (final instance in AppConfig.pipedInstances) {
      try {
        final query = _buildSearchQuery(track);
        
        final response = await _dio.get(
          '$instance/search',
          queryParameters: {
            'q': query,
            'filter': 'music_songs',
          },
        );
        
        if (response.data['items'] == null || 
            (response.data['items'] as List).isEmpty) {
          continue;
        }
        
        final items = response.data['items'] as List;
        final bestMatch = _findBestPipedMatch(items, track);
        
        if (bestMatch == null) continue;
        
        // Get stream URL
        final videoId = bestMatch['url'].toString().split('=').last;
        final streamResponse = await _dio.get('$instance/streams/$videoId');
        
        final audioStreams = streamResponse.data['audioStreams'] as List?;
        if (audioStreams == null || audioStreams.isEmpty) {
          continue;
        }
        
        // Get highest quality audio stream
        final audio = audioStreams.reduce((a, b) => 
          (a['bitrate'] ?? 0) > (b['bitrate'] ?? 0) ? a : b
        );
        
        return AudioStreamResult(
          url: audio['url'],
          title: bestMatch['title'],
          author: bestMatch['uploaderName'] ?? 'Unknown',
          durationSeconds: bestMatch['duration'] ?? 0,
          thumbnailUrl: bestMatch['thumbnail'],
          quality: AudioQuality.high,
        );
      } catch (e) {
        if (kDebugMode) {
          print('Piped instance $instance failed: $e');
        }
        continue;
      }
    }
    return null;
  }
  
  /// Search Invidious instance for audio
  Future<AudioStreamResult?> _searchInvidious(Track track) async {
    for (final instance in AppConfig.invidiousInstances) {
      try {
        final query = _buildSearchQuery(track);
        
        final response = await _dio.get(
          '$instance/api/v1/search',
          queryParameters: {
            'q': query,
            'type': 'music',
          },
        );
        
        if (response.data == null || (response.data as List).isEmpty) {
          continue;
        }
        
        final items = response.data as List;
        final bestMatch = _findBestInvidiousMatch(items, track);
        
        if (bestMatch == null) continue;
        
        // Get audio stream
        final videoId = bestMatch['videoId'];
        final streamResponse = await _dio.get(
          '$instance/api/v1/videos/$videoId',
        );
        
        final audioStreams = streamResponse.data['adaptiveFormats'] as List?;
        if (audioStreams == null || audioStreams.isEmpty) {
          continue;
        }
        
        // Filter audio-only and get highest quality
        final audioOnly = audioStreams
            .where((s) => s['type']?.toString().contains('audio') ?? false)
            .toList();
        
        if (audioOnly.isEmpty) continue;
        
        final audio = audioOnly.reduce((a, b) => 
          (a['bitrate'] ?? 0) > (b['bitrate'] ?? 0) ? a : b
        );
        
        return AudioStreamResult(
          url: audio['url'],
          title: bestMatch['title'],
          author: bestMatch['author'] ?? 'Unknown',
          durationSeconds: bestMatch['lengthSeconds'] ?? 0,
          quality: AudioQuality.high,
        );
      } catch (e) {
        if (kDebugMode) {
          print('Invidious instance $instance failed: $e');
        }
        continue;
      }
    }
    return null;
  }
  
  /// Build search query from track metadata
  String _buildSearchQuery(Track track) {
    // Create a clean search query
    // Format: "Song Name Artist Name official audio"
    return '${track.name} ${track.artistName} official audio';
  }
  
  /// Find best matching video using fuzzy matching algorithm
  Video? _findBestMatch(List<Video> videos, Track track) {
    if (videos.isEmpty) return null;
    
    double bestScore = 0;
    Video? bestVideo;
    
    for (final video in videos) {
      // Calculate similarity score
      final score = _calculateSimilarity(
        video.title.toLowerCase(),
        video.author.toLowerCase(),
        track.name.toLowerCase(),
        track.artistName.toLowerCase(),
        video.duration,
        Duration(milliseconds: track.durationMs),
      );
      
      if (score > bestScore) {
        bestScore = score;
        bestVideo = video;
      }
    }
    
    // Return only if score is above threshold (60%)
    return bestScore > 0.6 ? bestVideo : null;
  }
  
  /// Find best match from Piped results
  Map<String, dynamic>? _findBestPipedMatch(List<dynamic> items, Track track) {
    if (items.isEmpty) return null;
    
    double bestScore = 0;
    Map<String, dynamic>? bestItem;
    
    for (final item in items) {
      final title = (item['title'] ?? '').toString().toLowerCase();
      final uploader = (item['uploaderName'] ?? '').toString().toLowerCase();
      final duration = Duration(seconds: item['duration'] ?? 0);
      
      final score = _calculateSimilarity(
        title,
        uploader,
        track.name.toLowerCase(),
        track.artistName.toLowerCase(),
        duration,
        Duration(milliseconds: track.durationMs),
      );
      
      if (score > bestScore) {
        bestScore = score;
        bestItem = item;
      }
    }
    
    return bestScore > 0.6 ? bestItem : null;
  }
  
  /// Find best match from Invidious results
  Map<String, dynamic>? _findBestInvidiousMatch(List<dynamic> items, Track track) {
    if (items.isEmpty) return null;
    
    double bestScore = 0;
    Map<String, dynamic>? bestItem;
    
    for (final item in items) {
      final title = (item['title'] ?? '').toString().toLowerCase();
      final author = (item['author'] ?? '').toString().toLowerCase();
      final duration = Duration(seconds: item['lengthSeconds'] ?? 0);
      
      final score = _calculateSimilarity(
        title,
        author,
        track.name.toLowerCase(),
        track.artistName.toLowerCase(),
        duration,
        Duration(milliseconds: track.durationMs),
      );
      
      if (score > bestScore) {
        bestScore = score;
        bestItem = item;
      }
    }
    
    return bestScore > 0.6 ? bestItem : null;
  }
  
  /// Calculate similarity score between video and track (fuzzy matching)
  double _calculateSimilarity(
    String videoTitle,
    String videoAuthor,
    String trackName,
    String artistName,
    Duration? videoDuration,
    Duration trackDuration,
  ) {
    double score = 0;
    
    // Title similarity (50% weight)
    final titleScore = _levenshteinSimilarity(videoTitle, trackName);
    score += titleScore * 0.5;
    
    // Artist similarity (30% weight)
    final artistScore = _levenshteinSimilarity(videoAuthor, artistName);
    score += artistScore * 0.3;
    
    // Duration similarity (20% weight)
    if (videoDuration != null) {
      final durationDiff = (videoDuration.inSeconds - trackDuration.inSeconds).abs();
      final durationScore = max(0, 1 - (durationDiff / 60)); // Allow 1 min difference
      score += durationScore * 0.2;
    }
    
    return score;
  }
  
  /// Calculate Levenshtein distance similarity
  double _levenshteinSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;
    
    // Check if one contains the other
    if (s1.contains(s2) || s2.contains(s1)) {
      return 0.8;
    }
    
    final distance = _levenshteinDistance(s1, s2);
    final maxLen = max(s1.length, s2.length);
    return 1 - (distance / maxLen);
  }
  
  /// Calculate Levenshtein distance
  int _levenshteinDistance(String s1, String s2) {
    final len1 = s1.length;
    final len2 = s2.length;
    
    final distances = List.generate(
      len1 + 1,
      (i) => List.filled(len2 + 1, 0),
    );
    
    for (var i = 0; i <= len1; i++) {
      distances[i][0] = i;
    }
    
    for (var j = 0; j <= len2; j++) {
      distances[0][j] = j;
    }
    
    for (var i = 1; i <= len1; i++) {
      for (var j = 1; j <= len2; j++) {
        final cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        distances[i][j] = [
          distances[i - 1][j] + 1,
          distances[i][j - 1] + 1,
          distances[i - 1][j - 1] + cost,
        ].reduce(min);
      }
    }
    
    return distances[len1][len2];
  }
  
  /// Convert bitrate to quality enum
  AudioQuality _getQualityFromBitrate(int kbps) {
    if (kbps >= 192) return AudioQuality.high;
    if (kbps >= 128) return AudioQuality.medium;
    return AudioQuality.low;
  }
  
  /// Dispose resources
  void dispose() {
    _youtube.close();
  }
}
