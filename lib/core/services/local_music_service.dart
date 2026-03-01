import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/track.dart';

/// Local Music Service - Scans and manages device's local music files
class LocalMusicService {
  static final LocalMusicService _instance = LocalMusicService._internal();
  factory LocalMusicService() => _instance;
  LocalMusicService._internal();
  
  final OnAudioQuery _audioQuery = OnAudioQuery();
  List<Track> _localTracks = [];
  bool _hasPermission = false;
  
  List<Track> get localTracks => _localTracks;
  bool get hasPermission => _hasPermission;
  
  /// Check if storage permission is granted
  Future<bool> checkPermission() async {
    try {
      // For Android 13+ (API 33+), check READ_MEDIA_AUDIO
      // For older versions, check READ_EXTERNAL_STORAGE
      
      if (await Permission.audio.isGranted) {
        _hasPermission = true;
        return true;
      }
      
      if (await Permission.storage.isGranted) {
        _hasPermission = true;
        return true;
      }
      
      _hasPermission = false;
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking permission: $e');
      }
      return false;
    }
  }
  
  /// Request storage permission
  Future<bool> requestPermission() async {
    try {
      // Try audio permission first (Android 13+)
      PermissionStatus audioStatus = await Permission.audio.request();
      
      if (audioStatus.isGranted) {
        _hasPermission = true;
        if (kDebugMode) {
          print('✅ Audio permission granted');
        }
        return true;
      }
      
      // Fallback to storage permission (older Android)
      PermissionStatus storageStatus = await Permission.storage.request();
      
      if (storageStatus.isGranted) {
        _hasPermission = true;
        if (kDebugMode) {
          print('✅ Storage permission granted');
        }
        return true;
      }
      
      if (audioStatus.isPermanentlyDenied || storageStatus.isPermanentlyDenied) {
        if (kDebugMode) {
          print('⚠️ Permission permanently denied. Opening settings...');
        }
        await openAppSettings();
      }
      
      _hasPermission = false;
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Error requesting permission: $e');
      }
      return false;
    }
  }
  
  /// Scan device for local music files
  Future<List<Track>> scanLocalMusic() async {
    try {
      if (!_hasPermission) {
        final granted = await requestPermission();
        if (!granted) {
          if (kDebugMode) {
            print('Permission denied, cannot scan music');
          }
          return [];
        }
      }
      
      if (kDebugMode) {
        print('Scanning local music files...');
      }
      
      // Query all songs from device
      List<SongModel> songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );
      
      if (kDebugMode) {
        print('Found ${songs.length} local music files');
      }
      
      // Convert to Track model
      _localTracks = songs.map((song) => _convertToTrack(song)).toList();
      
      return _localTracks;
    } catch (e) {
      if (kDebugMode) {
        print('Error scanning local music: $e');
      }
      return [];
    }
  }
  
  /// Convert SongModel to Track
  Track _convertToTrack(SongModel song) {
    return Track.fromLocal(
      id: song.id.toString(),
      title: song.title,
      artist: song.artist ?? 'Unknown Artist',
      album: song.album ?? 'Unknown Album',
      duration: song.duration ?? 0,
      filePath: song.uri ?? '', // File path for local playback
    );
  }
  
  /// Get album art for a local song
  Future<Uint8List?> getAlbumArt(int songId) async {
    try {
      return await _audioQuery.queryArtwork(
        songId,
        ArtworkType.AUDIO,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error loading album art: $e');
      }
      return null;
    }
  }
  
  /// Search local music
  List<Track> searchLocal(String query) {
    if (query.isEmpty) return _localTracks;
    
    final lowerQuery = query.toLowerCase();
    return _localTracks.where((track) {
      return track.name.toLowerCase().contains(lowerQuery) ||
          track.artistName.toLowerCase().contains(lowerQuery) ||
          track.albumName.toLowerCase().contains(lowerQuery);
    }).toList();
  }
  
  /// Filter by artist
  List<Track> getTracksByArtist(String artist) {
    return _localTracks
        .where((track) => track.artistName == artist)
        .toList();
  }
  
  /// Filter by album
  List<Track> getTracksByAlbum(String album) {
    return _localTracks
        .where((track) => track.albumName == album)
        .toList();
  }
  
  /// Get all unique artists
  List<String> getAllArtists() {
    return _localTracks
        .map((track) => track.artistName)
        .toSet()
        .toList()
      ..sort();
  }
  
  /// Get all unique albums
  List<String> getAllAlbums() {
    return _localTracks
        .map((track) => track.albumName)
        .toSet()
        .toList()
      ..sort();
  }
}
