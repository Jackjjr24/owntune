import 'package:equatable/equatable.dart';

class Track extends Equatable {
  final String id;
  final String name;
  final String artistName;
  final List<String> artists;
  final String albumName;
  final String? albumArtUrl;
  final int durationMs;
  final String? previewUrl;
  final String uri;
  
  const Track({
    required this.id,
    required this.name,
    required this.artistName,
    required this.artists,
    required this.albumName,
    this.albumArtUrl,
    required this.durationMs,
    this.previewUrl,
    required this.uri,
  });
  
  factory Track.fromSpotify(Map<String, dynamic> json) {
    final artists = (json['artists'] as List?)
        ?.map((a) => a['name'] as String)
        .toList() ?? [];
    
    return Track(
      id: json['id'] as String,
      name: json['name'] as String,
      artistName: artists.isNotEmpty ? artists.first : 'Unknown Artist',
      artists: artists,
      albumName: json['album']?['name'] as String? ?? 'Unknown Album',
      albumArtUrl: json['album']?['images']?[0]?['url'] as String?,
      durationMs: json['duration_ms'] as int? ?? 0,
      previewUrl: json['preview_url'] as String?,
      uri: json['uri'] as String,
    );
  }
  
  String get searchQuery => '$name $artistName';
  
  String get displayDuration {
    final duration = Duration(milliseconds: durationMs);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
  
  @override
  List<Object?> get props => [id];
}
