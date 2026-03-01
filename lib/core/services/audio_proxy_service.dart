import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Audio Proxy Service - Creates a local HTTP server that proxies YouTube streams
/// with proper headers to avoid 403 errors on Android
class AudioProxyService {
  static final AudioProxyService _instance = AudioProxyService._internal();
  factory AudioProxyService() => _instance;
  AudioProxyService._internal();

  HttpServer? _server;
  String? _proxyUrl;
  final Map<String, String> _urlCache = {};

  /// Get the proxy URL for a YouTube stream URL
  String? get proxyBaseUrl => _proxyUrl;

  /// Start the local proxy server
  Future<void> start() async {
    if (_server != null) {
      if (kDebugMode) {
        print('🔄 Proxy server already running at $_proxyUrl');
      }
      return;
    }

    try {
      // Start server on localhost with a random port
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final port = _server!.port;
      _proxyUrl = 'http://127.0.0.1:$port';

      if (kDebugMode) {
        print('🚀 Proxy server started at $_proxyUrl');
      }

      // Handle incoming requests
      _server!.listen(_handleRequest);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to start proxy server: $e');
      }
    }
  }

  /// Stop the proxy server
  Future<void> stop() async {
    await _server?.close();
    _server = null;
    _proxyUrl = null;
    _urlCache.clear();
    
    if (kDebugMode) {
      print('🛑 Proxy server stopped');
    }
  }

  /// Generate a proxy URL for a given YouTube stream URL
  String getProxyUrl(String originalUrl) {
    // Create a unique ID for this URL
    final urlId = originalUrl.hashCode.abs().toString();
    _urlCache[urlId] = originalUrl;
    
    return '$_proxyUrl/$urlId';
  }

  /// Handle HTTP requests from the audio player
  Future<void> _handleRequest(HttpRequest request) async {
    try {
      // Extract URL ID from path
      final urlId = request.uri.pathSegments.isNotEmpty 
          ? request.uri.pathSegments[0] 
          : null;

      if (urlId == null || !_urlCache.containsKey(urlId)) {
        request.response.statusCode = HttpStatus.notFound;
        request.response.write('URL not found');
        await request.response.close();
        return;
      }

      final originalUrl = _urlCache[urlId]!;

      if (kDebugMode) {
        print('🔄 Proxying request for URL ID: $urlId');
      }

      // Create a client request with proper headers
      final client = http.Client();
      final streamRequest = http.Request('GET', Uri.parse(originalUrl));
      
      // Add comprehensive headers that YouTube accepts
      // Don't include Origin header as it triggers bot detection
      streamRequest.headers.addAll({
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
        'Accept': '*/*',
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept-Encoding': 'gzip, deflate, br',
      });

      // Handle range requests (important for seeking)
      if (request.headers.value('range') != null) {
        streamRequest.headers['Range'] = request.headers.value('range')!;
      }

      if (kDebugMode) {
        print('  → Fetching with headers: ${streamRequest.headers}');
      }

      // Send request to YouTube
      final streamResponse = await client.send(streamRequest);

      if (kDebugMode) {
        print('  ← Response status: ${streamResponse.statusCode}');
      }

      // Set response headers
      request.response.statusCode = streamResponse.statusCode;
      request.response.headers.contentType = streamResponse.headers['content-type'] != null
          ? ContentType.parse(streamResponse.headers['content-type']!)
          : ContentType('audio', 'webm');
      
      if (streamResponse.headers['content-length'] != null) {
        request.response.headers.contentLength = int.parse(streamResponse.headers['content-length']!);
      }
      
      if (streamResponse.headers['content-range'] != null) {
        request.response.headers.set('Content-Range', streamResponse.headers['content-range']!);
      }
      
      if (streamResponse.headers['accept-ranges'] != null) {
        request.response.headers.set('Accept-Ranges', streamResponse.headers['accept-ranges']!);
      }

      // Stream the response
      await streamResponse.stream.pipe(request.response);
      
      client.close();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Proxy error: $e');
      }
      
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.write('Proxy error: $e');
      await request.response.close();
    }
  }
}
