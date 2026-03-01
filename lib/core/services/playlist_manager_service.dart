import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../models/playlist.dart';
import '../models/track.dart';

/// Playlist Manager Service
/// Manages locally stored playlists (imported from YouTube, custom playlists, etc.)
class PlaylistManagerService {
  static final PlaylistManagerService _instance = PlaylistManagerService._internal();
  factory PlaylistManagerService() => _instance;
  PlaylistManagerService._internal();
  
  static const String _playlistsBoxName = 'playlists';
  Box<Map>? _playlistsBox;
  
  /// Initialize Hive box
  Future<void> initialize() async {
    try {
      _playlistsBox = await Hive.openBox<Map>(_playlistsBoxName);
      if (kDebugMode) {
        print('📦 Playlist storage initialized');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing playlist storage: $e');
      }
    }
  }
  
  /// Save imported playlist
  Future<void> savePlaylist(Playlist playlist) async {
    await _ensureInitialized();
    
    try {
      final playlistData = {
        'id': playlist.id,
        'name': playlist.name,
        'description': playlist.description,
        'imageUrl': playlist.imageUrl,
        'totalTracks': playlist.totalTracks,
        'ownerId': playlist.ownerId,
        'tracks': playlist.tracks.map((track) => {
          'id': track.id,
          'name': track.name,
          'artistName': track.artistName,
          'artists': track.artists,
          'albumName': track.albumName,
          'albumArtUrl': track.albumArtUrl,
          'durationMs': track.durationMs,
          'uri': track.uri,
          'isLocal': track.isLocal,
        }).toList(),
        'createdAt': DateTime.now().toIso8601String(),
      };
      
      await _playlistsBox!.put(playlist.id, playlistData);
      
      if (kDebugMode) {
        print('✅ Saved playlist: ${playlist.name}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error saving playlist: $e');
      }
      rethrow;
    }
  }
  
  /// Get all saved playlists
  Future<List<Playlist>> getAllPlaylists() async {
    await _ensureInitialized();
    
    try {
      final playlists = <Playlist>[];
      
      for (final entry in _playlistsBox!.values) {
        final playlist = _parsePlaylist(entry);
        if (playlist != null) {
          playlists.add(playlist);
        }
      }
      
      if (kDebugMode) {
        print('📚 Loaded ${playlists.length} playlists');
      }
      
      return playlists;
    } catch (e) {
      if (kDebugMode) {
        print('Error loading playlists: $e');
      }
      return [];
    }
  }
  
  /// Get playlist by ID
  Future<Playlist?> getPlaylist(String id) async {
    await _ensureInitialized();
    
    try {
      final data = _playlistsBox!.get(id);
      if (data == null) return null;
      
      return _parsePlaylist(data);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting playlist: $e');
      }
      return null;
    }
  }
  
  /// Delete playlist
  Future<void> deletePlaylist(String id) async {
    await _ensureInitialized();
    
    try {
      await _playlistsBox!.delete(id);
      
      if (kDebugMode) {
        print('🗑️ Deleted playlist: $id');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting playlist: $e');
      }
      rethrow;
    }
  }
  
  /// Update playlist (e.g., add/remove tracks)
  Future<void> updatePlaylist(Playlist playlist) async {
    await savePlaylist(playlist);
  }
  
  /// Parse playlist from stored data
  Playlist? _parsePlaylist(Map data) {
    try {
      final tracks = (data['tracks'] as List?)?.map((trackData) {
        return Track(
          id: trackData['id'] as String,
          name: trackData['name'] as String,
          artistName: trackData['artistName'] as String,
          artists: List<String>.from(trackData['artists'] ?? []),
          albumName: trackData['albumName'] as String,
          albumArtUrl: trackData['albumArtUrl'] as String?,
          durationMs: trackData['durationMs'] as int,
          uri: trackData['uri'] as String,
          isLocal: trackData['isLocal'] as bool? ?? false,
        );
      }).toList() ?? [];
      
      return Playlist(
        id: data['id'] as String,
        name: data['name'] as String,
        description: data['description'] as String?,
        imageUrl: data['imageUrl'] as String?,
        totalTracks: data['totalTracks'] as int,
        tracks: tracks,
        ownerId: data['ownerId'] as String,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error parsing playlist: $e');
      }
      return null;
    }
  }
  
  /// Ensure box is initialized
  Future<void> _ensureInitialized() async {
    if (_playlistsBox == null || !_playlistsBox!.isOpen) {
      await initialize();
    }
  }
  
  /// Clear all playlists
  Future<void> clearAll() async {
    await _ensureInitialized();
    await _playlistsBox!.clear();
    
    if (kDebugMode) {
      print('🗑️ Cleared all playlists');
    }
  }
}
