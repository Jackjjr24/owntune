class AudioStreamResult {
  final String url;
  final String title;
  final String author;
  final int durationSeconds;
  final String? thumbnailUrl;
  final AudioQuality quality;
  
  const AudioStreamResult({
    required this.url,
    required this.title,
    required this.author,
    required this.durationSeconds,
    this.thumbnailUrl,
    this.quality = AudioQuality.medium,
  });
}

enum AudioQuality {
  low,
  medium,
  high,
}

enum AudioSource {
  youtube,
  piped,
  invidious,
}
