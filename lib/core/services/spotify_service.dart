import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../config/app_config.dart';
import '../models/track.dart';
import '../models/playlist.dart';
import 'spotify_auth_service.dart';

class SpotifyService {
  static final SpotifyService _instance = SpotifyService._internal();
  factory SpotifyService() => _instance;
  SpotifyService._internal();
  
  final Dio _dio = Dio();
  final SpotifyAuthService _authService = SpotifyAuthService();
  String? _accessToken;
  DateTime? _tokenExpiry;
  
  // Check if user is authenticated (for user-specific data)
  bool get isUserAuthenticated => _authService.isAuthenticated;
  
  // Check if service has valid token (client or user)
  bool get isAuthenticated => _accessToken != null && 
    (_tokenExpiry?.isAfter(DateTime.now()) ?? false);
  
  // Get access token using Client Credentials Flow
  Future<void> authenticate() async {
    try {
      final credentials = base64Encode(
        utf8.encode('${AppConfig.spotifyClientId}:${AppConfig.spotifyClientSecret}'),
      );
      
      final response = await _dio.post(
        'https://accounts.spotify.com/api/token',
        data: {'grant_type': 'client_credentials'},
        options: Options(
          headers: {
            'Authorization': 'Basic $credentials',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        ),
      );
      
      _accessToken = response.data['access_token'];
      final expiresIn = response.data['expires_in'] as int;
      _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn));
      
      // Cache the token
      final box = await Hive.openBox('cache');
      await box.put('spotify_token', _accessToken);
      await box.put('token_expiry', _tokenExpiry?.toIso8601String());
      
      if (kDebugMode) {
        print('Spotify authenticated successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Spotify authentication error: $e');
      }
      rethrow;
    }
  }
  
  // Ensure we have a valid token (prefer user token if available)
  Future<void> _ensureAuthenticated({bool requireUser = false}) async {
    // Try to use user token first
    if (_authService.isAuthenticated) {
      _accessToken = await _authService.getValidAccessToken();
      if (_accessToken != null) {
        if (kDebugMode) {
          print('Using user access token');
        }
        return;
      }
    }
    
    // If user token required but not available, throw error
    if (requireUser) {
      if (kDebugMode) {
        print('User authentication required but not authenticated');
      }
      throw Exception('User authentication required. Please login with Spotify.');
    }
    
    // Fall back to client credentials for search
    if (!isAuthenticated) {
      if (kDebugMode) {
        print('No valid token, getting client credentials...');
      }
      
      // Try to load from cache first
      final box = await Hive.openBox('cache');
      final cachedToken = box.get('spotify_token');
      final cachedExpiry = box.get('token_expiry');
      
      if (cachedToken != null && cachedExpiry != null) {
        _accessToken = cachedToken;
        _tokenExpiry = DateTime.parse(cachedExpiry);
      }
      
      // If still not valid, authenticate
      if (!isAuthenticated) {
        await authenticate();
      }
    }
  }
  
  // Search for tracks
  Future<List<Track>> searchTracks(String query, {int limit = 20}) async {
    await _ensureAuthenticated();
    
    try {
      final response = await _dio.get(
        'https://api.spotify.com/v1/search',
        queryParameters: {
          'q': query,
          'type': 'track',
          'limit': limit,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      final items = response.data['tracks']['items'] as List;
      return items.map((item) => Track.fromSpotify(item)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Search tracks error: $e');
      }
      return [];
    }
  }
  
  // Get track by ID
  Future<Track?> getTrack(String trackId) async {
    await _ensureAuthenticated();
    
    try {
      final response = await _dio.get(
        'https://api.spotify.com/v1/tracks/$trackId',
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      return Track.fromSpotify(response.data);
    } catch (e) {
      if (kDebugMode) {
        print('Get track error: $e');
      }
      return null;
    }
  }

  // Get user playlists
  Future<List<Playlist>> getUserPlaylists() async {
    await _ensureAuthenticated(requireUser: true);
    
    try {
      final response = await _dio.get(
        'https://api.spotify.com/v1/me/playlists',
        queryParameters: {
          'limit': 50,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      final items = response.data['items'] as List;
      final playlists = items.map((item) => Playlist.fromSpotify(item)).toList();
      
      if (kDebugMode) {
        print('✅ Successfully loaded ${playlists.length} playlists');
      }
      
      return playlists;
    } catch (e) {
      if (kDebugMode) {
        print('Get user playlists error: $e');
        if (e is DioException && e.response?.statusCode == 403) {
          print('\n════════════════════════════════════════');
          print('⚠️  SPOTIFY 403 ERROR - USER NOT REGISTERED');
          print('════════════════════════════════════════');
          print('API Response: ${e.response?.data}');
          print('\nPossible reasons:');
          print('1. Email not fully registered (wait 10 minutes)');
          print('2. Email mismatch (check Spotify login email)');
          print('3. Not saved in Dashboard properly');
          print('\nMeanwhile, you can:');
          print('• Search for songs and play them');
          print('• Use the app without playlists');
          print('════════════════════════════════════════\n');
        }
      }
      rethrow;
    }
  }
  
  // Get user's saved tracks (liked songs)
  Future<List<Track>> getUserSavedTracks({int limit = 50}) async {
    await _ensureAuthenticated(requireUser: true);
    
    try {
      final response = await _dio.get(
        'https://api.spotify.com/v1/me/tracks',
        queryParameters: {
          'limit': limit,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      final items = response.data['items'] as List;
      return items
          .where((item) => item['track'] != null)
          .map((item) => Track.fromSpotify(item['track']))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Get user saved tracks error: $e');
      }
      rethrow;
    }
  }
  
  // Get user's top tracks
  Future<List<Track>> getUserTopTracks({
    String timeRange = 'medium_term',
    int limit = 20,
  }) async {
    await _ensureAuthenticated(requireUser: true);
    
    try {
      final response = await _dio.get(
        'https://api.spotify.com/v1/me/top/tracks',
        queryParameters: {
          'time_range': timeRange, // long_term, medium_term, short_term
          'limit': limit,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      final items = response.data['items'] as List;
      return items.map((item) => Track.fromSpotify(item)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Get user top tracks error: $e');
      }
      rethrow;
    }
  }
  
  // Get user profile
  Future<Map<String, dynamic>?> getUserProfile() async {
    await _ensureAuthenticated(requireUser: true);
    
    try {
      final response = await _dio.get(
        'https://api.spotify.com/v1/me',
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      return response.data;
    } catch (e) {
      if (kDebugMode) {
        print('Get user profile error: $e');
      }
      return null;
    }
  }
  
  // Get playlist tracks
  Future<List<Track>> getPlaylistTracks(String playlistId) async {
    // User playlists require user authentication
    await _ensureAuthenticated(requireUser: true);
    
    try {
      if (kDebugMode) {
        print('Fetching tracks for playlist: $playlistId');
      }
      
      final response = await _dio.get(
        'https://api.spotify.com/v1/playlists/$playlistId/tracks',
        queryParameters: {
          'limit': 100,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      final items = response.data['items'] as List;
      final tracks = items
          .where((item) => item['track'] != null)
          .map((item) => Track.fromSpotify(item['track']))
          .toList();
      
      if (kDebugMode) {
        print('Loaded ${tracks.length} tracks from playlist');
      }
      
      return tracks;
    } catch (e) {
      if (kDebugMode) {
        print('Get playlist tracks error: $e');
        if (e is DioException) {
          print('Response: ${e.response?.data}');
        }
      }
      rethrow;
    }
  }
  
  // Get recommendations based on track
  Future<List<Track>> getRecommendations({
    required String seedTrackId,
    int limit = 20,
  }) async {
    await _ensureAuthenticated();
    
    try {
      final response = await _dio.get(
        'https://api.spotify.com/v1/recommendations',
        queryParameters: {
          'seed_tracks': seedTrackId,
          'limit': limit,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );
      
      final items = response.data['tracks'] as List;
      return items.map((item) => Track.fromSpotify(item)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Get recommendations error: $e');
      }
      return [];
    }
  }
}
