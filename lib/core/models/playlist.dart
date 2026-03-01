import 'package:equatable/equatable.dart';
import 'track.dart';

class Playlist extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final int totalTracks;
  final List<Track> tracks;
  final String ownerId;
  
  const Playlist({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.totalTracks,
    this.tracks = const [],
    required this.ownerId,
  });
  
  factory Playlist.fromSpotify(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      imageUrl: json['images']?[0]?['url'] as String?,
      totalTracks: json['tracks']?['total'] as int? ?? 0,
      ownerId: json['owner']?['id'] as String? ?? '',
    );
  }
  
  Playlist copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    int? totalTracks,
    List<Track>? tracks,
    String? ownerId,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      totalTracks: totalTracks ?? this.totalTracks,
      tracks: tracks ?? this.tracks,
      ownerId: ownerId ?? this.ownerId,
    );
  }
  
  @override
  List<Object?> get props => [id];
}
