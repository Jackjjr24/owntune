import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';

/// Spotify OAuth Authentication Service
/// Handles user authentication with OAuth 2.0 Authorization Code Flow
class SpotifyAuthService {
  static final SpotifyAuthService _instance = SpotifyAuthService._internal();
  factory SpotifyAuthService() => _instance;
  SpotifyAuthService._internal();
  
  final Dio _dio = Dio();
  
  String? _accessToken;
  String? _refreshToken;
  DateTime? _tokenExpiry;
  
  // Check if user is authenticated
  bool get isAuthenticated => 
      _accessToken != null && 
      (_tokenExpiry?.isAfter(DateTime.now()) ?? false);
  
  String? get accessToken => _accessToken;
  
  /// Initialize - Load cached tokens
  Future<void> initialize() async {
    try {
      final box = await Hive.openBox('auth');
      
      _accessToken = box.get('access_token');
      _refreshToken = box.get('refresh_token');
      
      final expiryString = box.get('token_expiry');
      if (expiryString != null) {
        _tokenExpiry = DateTime.parse(expiryString);
      }
      
      // If token is expired but we have refresh token, refresh it
      if (_refreshToken != null && !isAuthenticated) {
        await refreshAccessToken();
      }
      
      if (kDebugMode) {
        print('Auth initialized. Authenticated: $isAuthenticated');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing auth: $e');
      }
    }
  }
  
  /// Start OAuth login flow
  Future<void> login() async {
    // Generate state for CSRF protection
    final state = _generateRandomString(16);
    
    // Save state for verification
    final box = await Hive.openBox('auth');
    await box.put('auth_state', state);
    
    // Required scopes for user data access
    const scopes = [
      'user-read-private',
      'user-read-email',
      'user-library-read',
      'user-top-read',
      'playlist-read-private',
      'playlist-read-collaborative',
      'user-read-playback-state',
      'user-modify-playback-state',
      'user-read-currently-playing',
      'user-read-recently-played',
    ];
    
    // Build authorization URL
    final authUrl = Uri.https('accounts.spotify.com', '/authorize', {
      'client_id': AppConfig.spotifyClientId,
      'response_type': 'code',
      'redirect_uri': AppConfig.spotifyRedirectUri,
      'state': state,
      'scope': scopes.join(' '),
      'show_dialog': 'true',
    });
    
    if (kDebugMode) {
      print('Opening auth URL: $authUrl');
    }
    
    // Launch browser for authentication
    if (await canLaunchUrl(authUrl)) {
      await launchUrl(authUrl, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not launch auth URL');
    }
  }
  
  /// Handle callback from OAuth redirect
  Future<bool> handleCallback(Uri uri) async {
    try {
      final code = uri.queryParameters['code'];
      final state = uri.queryParameters['state'];
      final error = uri.queryParameters['error'];
      
      if (error != null) {
        if (kDebugMode) {
          print('Auth error: $error');
        }
        return false;
      }
      
      if (code == null || state == null) {
        if (kDebugMode) {
          print('Missing code or state');
        }
        return false;
      }
      
      // Verify state
      final box = await Hive.openBox('auth');
      final savedState = box.get('auth_state');
      
      if (state != savedState) {
        if (kDebugMode) {
          print('State mismatch - possible CSRF attack');
        }
        return false;
      }
      
      // Exchange code for tokens
      return await _exchangeCodeForTokens(code);
    } catch (e) {
      if (kDebugMode) {
        print('Error handling callback: $e');
      }
      return false;
    }
  }
  
  /// Exchange authorization code for access token
  Future<bool> _exchangeCodeForTokens(String code) async {
    try {
      if (kDebugMode) {
        print('Exchanging authorization code for tokens...');
      }
      
      final credentials = base64Encode(
        utf8.encode('${AppConfig.spotifyClientId}:${AppConfig.spotifyClientSecret}'),
      );
      
      final response = await _dio.post(
        'https://accounts.spotify.com/api/token',
        data: {
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': AppConfig.spotifyRedirectUri,
        },
        options: Options(
          headers: {
            'Authorization': 'Basic $credentials',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        ),
      );
      
      if (kDebugMode) {
        print('Token exchange response: ${response.statusCode}');
      }
      
      await _saveTokens(response.data);
      
      if (kDebugMode) {
        print('Successfully authenticated with Spotify');
        print('Token expires in: ${response.data['expires_in']} seconds');
      }
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error exchanging code for tokens: $e');
        if (e is DioException) {
          print('Response data: ${e.response?.data}');
          print('Status code: ${e.response?.statusCode}');
        }
      }
      return false;
    }
  }
  
  /// Refresh access token using refresh token
  Future<bool> refreshAccessToken() async {
    if (_refreshToken == null) {
      return false;
    }
    
    try {
      final credentials = base64Encode(
        utf8.encode('${AppConfig.spotifyClientId}:${AppConfig.spotifyClientSecret}'),
      );
      
      final response = await _dio.post(
        'https://accounts.spotify.com/api/token',
        data: {
          'grant_type': 'refresh_token',
          'refresh_token': _refreshToken,
        },
        options: Options(
          headers: {
            'Authorization': 'Basic $credentials',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        ),
      );
      
      await _saveTokens(response.data);
      
      if (kDebugMode) {
        print('Access token refreshed');
      }
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error refreshing token: $e');
      }
      return false;
    }
  }
  
  /// Save tokens to local storage
  Future<void> _saveTokens(Map<String, dynamic> data) async {
    _accessToken = data['access_token'];
    
    // Refresh token might not be returned if already have one
    if (data['refresh_token'] != null) {
      _refreshToken = data['refresh_token'];
    }
    
    final expiresIn = data['expires_in'] as int;
    _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn));
    
    // Save to Hive
    final box = await Hive.openBox('auth');
    await box.put('access_token', _accessToken);
    if (_refreshToken != null) {
      await box.put('refresh_token', _refreshToken);
    }
    await box.put('token_expiry', _tokenExpiry?.toIso8601String());
  }
  
  /// Logout - Clear tokens
  Future<void> logout() async {
    _accessToken = null;
    _refreshToken = null;
    _tokenExpiry = null;
    
    final box = await Hive.openBox('auth');
    await box.clear();
    
    if (kDebugMode) {
      print('Logged out');
    }
  }
  
  /// Ensure we have valid token (refresh if needed)
  Future<String?> getValidAccessToken() async {
    if (isAuthenticated) {
      return _accessToken;
    }
    
    if (_refreshToken != null) {
      final success = await refreshAccessToken();
      if (success) {
        return _accessToken;
      }
    }
    
    return null;
  }
  
  /// Generate random string for state parameter
  String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    return List.generate(
      length,
      (index) => chars[(random + index) % chars.length],
    ).join();
  }
}
