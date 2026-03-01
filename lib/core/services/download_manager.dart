import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:hive/hive.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/track.dart';
import '../models/audio_stream.dart';
import 'youtube_audio_provider.dart';

/// Download Manager - Handles downloading tracks for offline playback
class DownloadManager {
  static final DownloadManager _instance = DownloadManager._internal();
  factory DownloadManager() => _instance;
  DownloadManager._internal();
  
  final Dio _dio = Dio();
  final YouTubeAudioProvider _youtubeProvider = YouTubeAudioProvider();
  final Map<String, double> _downloadProgress = {};
  
  Future<String> get _downloadPath async {
    final directory = await getApplicationDocumentsDirectory();
    final downloadDir = Directory('${directory.path}/downloads');
    
    if (!await downloadDir.exists()) {
      await downloadDir.create(recursive: true);
    }
    
    return downloadDir.path;
  }
  
  /// Check if track is downloaded
  Future<bool> isDownloaded(Track track) async {
    final box = await Hive.openBox('downloads');
    return box.containsKey(track.id);
  }
  
  /// Get download progress for a track
  double? getDownloadProgress(String trackId) {
    return _downloadProgress[trackId];
  }
  
  /// Download a track
  Future<bool> downloadTrack(Track track) async {
    try {
      // Request storage permission on mobile
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          if (kDebugMode) {
            print('Storage permission denied');
          }
          return false;
        }
      }
      
      // Get audio stream
      final audioStream = await _youtubeProvider.getAudioStream(track);
      
      if (audioStream == null) {
        if (kDebugMode) {
          print('Could not get audio stream for: ${track.name}');
        }
        return false;
      }
      
      // Prepare download path
      final downloadPath = await _downloadPath;
      final fileName = '${track.id}.m4a';
      final filePath = '$downloadPath/$fileName';
      
      // Download the audio file
      await _dio.download(
        audioStream.url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            final progress = received / total;
            _downloadProgress[track.id] = progress;
            
            if (kDebugMode) {
              print('Download progress: ${(progress * 100).toStringAsFixed(0)}%');
            }
          }
        },
      );
      
      // Save metadata to Hive
      final box = await Hive.openBox('downloads');
      await box.put(track.id, {
        'id': track.id,
        'name': track.name,
        'artistName': track.artistName,
        'albumName': track.albumName,
        'albumArtUrl': track.albumArtUrl,
        'durationMs': track.durationMs,
        'filePath': filePath,
        'downloadedAt': DateTime.now().toIso8601String(),
      });
      
      // Clean up progress
      _downloadProgress.remove(track.id);
      
      if (kDebugMode) {
        print('Successfully downloaded: ${track.name}');
      }
      
      // TODO: Embed metadata tags using audiotagger
      // await _embedMetadata(filePath, track);
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error downloading track: $e');
      }
      _downloadProgress.remove(track.id);
      return false;
    }
  }
  
  /// Get all downloaded tracks
  Future<List<Track>> getDownloadedTracks() async {
    try {
      final box = await Hive.openBox('downloads');
      final tracks = <Track>[];
      
      for (final key in box.keys) {
        final data = box.get(key) as Map;
        
        tracks.add(Track(
          id: data['id'] as String,
          name: data['name'] as String,
          artistName: data['artistName'] as String,
          artists: [data['artistName'] as String],
          albumName: data['albumName'] as String,
          albumArtUrl: data['albumArtUrl'] as String?,
          durationMs: data['durationMs'] as int,
          uri: 'local:track:${data['id']}',
        ));
      }
      
      return tracks;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting downloaded tracks: $e');
      }
      return [];
    }
  }
  
  /// Get file path for downloaded track
  Future<String?> getDownloadedTrackPath(String trackId) async {
    try {
      final box = await Hive.openBox('downloads');
      final data = box.get(trackId) as Map?;
      
      if (data == null) return null;
      
      final filePath = data['filePath'] as String;
      
      // Check if file exists
      if (await File(filePath).exists()) {
        return filePath;
      } else {
        // File was deleted, remove from database
        await box.delete(trackId);
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error getting downloaded track path: $e');
      }
      return null;
    }
  }
  
  /// Delete downloaded track
  Future<bool> deleteDownload(String trackId) async {
    try {
      final box = await Hive.openBox('downloads');
      final data = box.get(trackId) as Map?;
      
      if (data == null) return false;
      
      final filePath = data['filePath'] as String;
      final file = File(filePath);
      
      if (await file.exists()) {
        await file.delete();
      }
      
      await box.delete(trackId);
      
      if (kDebugMode) {
        print('Deleted download: $trackId');
      }
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting download: $e');
      }
      return false;
    }
  }
  
  /// Get total size of downloads
  Future<int> getTotalDownloadSize() async {
    try {
      final box = await Hive.openBox('downloads');
      int totalSize = 0;
      
      for (final key in box.keys) {
        final data = box.get(key) as Map;
        final filePath = data['filePath'] as String;
        final file = File(filePath);
        
        if (await file.exists()) {
          totalSize += await file.length();
        }
      }
      
      return totalSize;
    } catch (e) {
      if (kDebugMode) {
        print('Error calculating download size: $e');
      }
      return 0;
    }
  }
  
  /// Format bytes to human readable string
  String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  
  /// Clear all downloads
  Future<void> clearAllDownloads() async {
    try {
      final box = await Hive.openBox('downloads');
      
      for (final key in box.keys) {
        await deleteDownload(key);
      }
      
      if (kDebugMode) {
        print('Cleared all downloads');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error clearing downloads: $e');
      }
    }
  }
}
