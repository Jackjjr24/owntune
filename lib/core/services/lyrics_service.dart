import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Lyrics Service - Fetches time-synced lyrics from LRCLib
class LyricsService {
  static final LyricsService _instance = LyricsService._internal();
  factory LyricsService() => _instance;
  LyricsService._internal();
  
  final Dio _dio = Dio();
  static const String _baseUrl = 'https://lrclib.net/api';
  
  /// Search for lyrics
  Future<LyricsResult?> searchLyrics({
    required String trackName,
    required String artistName,
    required int durationSeconds,
  }) async {
    try {
      final response = await _dio.get(
        '$_baseUrl/search',
        queryParameters: {
          'track_name': trackName,
          'artist_name': artistName,
          'duration': durationSeconds,
        },
      );
      
      if (response.data == null || (response.data as List).isEmpty) {
        return null;
      }
      
      final results = response.data as List;
      final firstResult = results.first;
      
      return LyricsResult.fromJson(firstResult);
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching lyrics: $e');
      }
      return null;
    }
  }
  
  /// Get lyrics by ID
  Future<LyricsResult?> getLyrics(int id) async {
    try {
      final response = await _dio.get('$_baseUrl/get/$id');
      
      if (response.data == null) {
        return null;
      }
      
      return LyricsResult.fromJson(response.data);
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching lyrics by ID: $e');
      }
      return null;
    }
  }
}

/// Lyrics Result Model
class LyricsResult {
  final int id;
  final String trackName;
  final String artistName;
  final String? albumName;
  final int duration;
  final String? plainLyrics;
  final String? syncedLyrics;
  
  const LyricsResult({
    required this.id,
    required this.trackName,
    required this.artistName,
    this.albumName,
    required this.duration,
    this.plainLyrics,
    this.syncedLyrics,
  });
  
  factory LyricsResult.fromJson(Map<String, dynamic> json) {
    return LyricsResult(
      id: json['id'] as int,
      trackName: json['trackName'] as String,
      artistName: json['artistName'] as String,
      albumName: json['albumName'] as String?,
      duration: json['duration'] as int,
      plainLyrics: json['plainLyrics'] as String?,
      syncedLyrics: json['syncedLyrics'] as String?,
    );
  }
  
  /// Parse synced lyrics into timed lines
  List<LyricsLine> get parsedLyrics {
    if (syncedLyrics == null) return [];
    
    final lines = <LyricsLine>[];
    final lyricsLines = syncedLyrics!.split('\n');
    
    for (final line in lyricsLines) {
      final match = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\](.*)').firstMatch(line);
      
      if (match != null) {
        final minutes = int.parse(match.group(1)!);
        final seconds = int.parse(match.group(2)!);
        final milliseconds = int.parse(match.group(3)!.padRight(3, '0'));
        final text = match.group(4)!.trim();
        
        final timestamp = Duration(
          minutes: minutes,
          seconds: seconds,
          milliseconds: milliseconds,
        );
        
        lines.add(LyricsLine(timestamp: timestamp, text: text));
      }
    }
    
    return lines;
  }
  
  bool get hasSyncedLyrics => syncedLyrics != null && syncedLyrics!.isNotEmpty;
  bool get hasPlainLyrics => plainLyrics != null && plainLyrics!.isNotEmpty;
}

/// Individual lyrics line with timestamp
class LyricsLine {
  final Duration timestamp;
  final String text;
  
  const LyricsLine({
    required this.timestamp,
    required this.text,
  });
  
  @override
  String toString() => '[${timestamp.inMinutes}:${(timestamp.inSeconds % 60).toString().padLeft(2, '0')}] $text';
}
