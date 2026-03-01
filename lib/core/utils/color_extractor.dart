import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Color Extractor - Extracts dominant colors from album art for dynamic theming
class ColorExtractor {
  static final ColorExtractor _instance = ColorExtractor._internal();
  factory ColorExtractor() => _instance;
  ColorExtractor._internal();
  
  final Map<String, Color> _colorCache = {};
  
  /// Extract dominant color from image URL
  Future<Color> extractDominantColor(String? imageUrl) async {
    if (imageUrl == null) {
      return const Color(0xFF1DB954); // Default Spotify green
    }
    
    // Check cache first
    if (_colorCache.containsKey(imageUrl)) {
      return _colorCache[imageUrl]!;
    }
    
    try {
      final imageProvider = CachedNetworkImageProvider(imageUrl);
      final paletteGenerator = await PaletteGenerator.fromImageProvider(
        imageProvider,
        maximumColorCount: 20,
      );
      
      // Try to get vibrant color first, fallback to dominant
      Color extractedColor = paletteGenerator.vibrantColor?.color ??
          paletteGenerator.dominantColor?.color ??
          const Color(0xFF1DB954);
      
      // Ensure color is not too dark or too light
      final hsl = HSLColor.fromColor(extractedColor);
      if (hsl.lightness < 0.3) {
        // Too dark, lighten it
        extractedColor = hsl.withLightness(0.4).toColor();
      } else if (hsl.lightness > 0.7) {
        // Too light, darken it
        extractedColor = hsl.withLightness(0.5).toColor();
      }
      
      // Cache the color
      _colorCache[imageUrl] = extractedColor;
      
      return extractedColor;
    } catch (e) {
      debugPrint('Error extracting color: $e');
      return const Color(0xFF1DB954);
    }
  }
  
  /// Get a color scheme based on the dominant color
  ColorScheme getColorScheme(Color dominantColor) {
    final hsl = HSLColor.fromColor(dominantColor);
    
    return ColorScheme.dark(
      primary: dominantColor,
      secondary: hsl.withLightness(0.6).toColor(),
      surface: const Color(0xFF121212),
      background: const Color(0xFF000000),
      error: const Color(0xFFCF6679),
    );
  }
  
  /// Clear color cache
  void clearCache() {
    _colorCache.clear();
  }
}
