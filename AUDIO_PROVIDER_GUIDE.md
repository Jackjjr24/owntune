# Sample YouTube Audio Provider Usage

This document demonstrates how to use the YouTube Audio Provider, which is the core component that finds and extracts audio streams for Spotify tracks.

## Basic Usage

```dart
import 'package:owntune/core/services/youtube_audio_provider.dart';
import 'package:owntune/core/models/track.dart';
import 'package:owntune/core/models/audio_stream.dart';

// Initialize the provider
final youtubeProvider = YouTubeAudioProvider();

// Create a track from Spotify metadata
final track = Track(
  id: 'spotify_track_id',
  name: 'Shape of You',
  artistName: 'Ed Sheeran',
  artists: ['Ed Sheeran'],
  albumName: '÷ (Divide)',
  albumArtUrl: 'https://i.scdn.co/image/...',
  durationMs: 233713,
  uri: 'spotify:track:...',
);

// Get the audio stream
final audioStream = await youtubeProvider.getAudioStream(track);

if (audioStream != null) {
  print('Audio URL: ${audioStream.url}');
  print('Title: ${audioStream.title}');
  print('Author: ${audioStream.author}');
  print('Duration: ${audioStream.durationSeconds}s');
  print('Quality: ${audioStream.quality}');
} else {
  print('Failed to find audio stream');
}
```

## How It Works

### 1. Search Query Construction

The provider builds an optimized search query:

```dart
String _buildSearchQuery(Track track) {
  return '${track.name} ${track.artistName} official audio';
}
```

**Example:**
- Input: Track("Shape of You", "Ed Sheeran")
- Query: "Shape of You Ed Sheeran official audio"

### 2. Fuzzy Matching Algorithm

The provider uses a sophisticated fuzzy matching algorithm to find the best match:

```dart
double _calculateSimilarity(
  String videoTitle,
  String videoAuthor,
  String trackName,
  String artistName,
  Duration? videoDuration,
  Duration trackDuration,
) {
  // Title similarity (50% weight)
  final titleScore = _levenshteinSimilarity(videoTitle, trackName);
  
  // Artist similarity (30% weight)
  final artistScore = _levenshteinSimilarity(videoAuthor, artistName);
  
  // Duration similarity (20% weight)
  final durationScore = /* calculated based on duration difference */;
  
  return (titleScore * 0.5) + (artistScore * 0.3) + (durationScore * 0.2);
}
```

**Scoring Criteria:**
- **Title Match**: 50% weight - Compares video title with track name
- **Artist Match**: 30% weight - Compares uploader with artist name
- **Duration Match**: 20% weight - Allows up to 1 minute difference

**Threshold**: Only results with >60% similarity are accepted

### 3. Multi-Source Fallback

If YouTube fails, the provider automatically tries alternative sources:

```dart
// 1. Try YouTube first (most reliable)
final result = await _searchYouTube(track);
if (result != null) return result;

// 2. Fallback to Piped
final pipedResult = await _searchPiped(track);
if (pipedResult != null) return pipedResult;

// 3. Last resort: Invidious
final invidiousResult = await _searchInvidious(track);
return invidiousResult;
```

### 4. Audio Stream Extraction

Using `youtube_explode_dart`, the provider extracts audio-only streams:

```dart
// Get the video manifest
final manifest = await _youtube.videos.streamsClient.getManifest(videoId);

// Get audio-only stream (prefer highest quality)
final audioStream = manifest.audioOnly
    .where((s) => s.codec.mimeType.contains('audio'))
    .reduce((a, b) => a.bitrate > b.bitrate ? a : b);

// Return the direct URL
return audioStream.url.toString();
```

## Advanced Usage

### Custom Quality Preferences

```dart
// Modify the provider to prefer specific qualities
class CustomYouTubeProvider extends YouTubeAudioProvider {
  AudioQuality preferredQuality = AudioQuality.high;
  
  @override
  Future<AudioStreamResult?> getAudioStream(Track track) async {
    final result = await super.getAudioStream(track);
    
    // Filter by quality
    if (result != null && result.quality != preferredQuality) {
      // Retry with different parameters
    }
    
    return result;
  }
}
```

### Custom Piped Instances

```dart
// Add your own Piped instances in app_config.dart
static const List<String> pipedInstances = [
  'https://your-piped-instance.com',
  'https://pipedapi.kavin.rocks',
  'https://pipedapi-libre.kavin.rocks',
];
```

### Error Handling

```dart
try {
  final audioStream = await youtubeProvider.getAudioStream(track);
  
  if (audioStream == null) {
    // Handle case where no stream was found
    print('No audio stream available for: ${track.name}');
    // Maybe show error to user or try alternative track
  } else {
    // Play the audio stream
    await audioPlayer.setUrl(audioStream.url);
    await audioPlayer.play();
  }
} catch (e) {
  // Handle exceptions
  print('Error getting audio stream: $e');
  // Show error message to user
}
```

## Performance Considerations

### Caching Results

```dart
// Cache audio stream URLs to avoid repeated searches
final Map<String, AudioStreamResult> _streamCache = {};

Future<AudioStreamResult?> getAudioStreamCached(Track track) async {
  // Check cache first
  if (_streamCache.containsKey(track.id)) {
    return _streamCache[track.id];
  }
  
  // Get fresh stream
  final result = await youtubeProvider.getAudioStream(track);
  
  // Cache the result
  if (result != null) {
    _streamCache[track.id] = result;
  }
  
  return result;
}
```

### Parallel Searches

```dart
// Search multiple sources simultaneously
Future<AudioStreamResult?> getAudioStreamParallel(Track track) async {
  final results = await Future.wait([
    _searchYouTube(track),
    _searchPiped(track),
    _searchInvidious(track),
  ]);
  
  // Return first non-null result
  return results.firstWhere(
    (r) => r != null,
    orElse: () => null,
  );
}
```

## Matching Examples

### Example 1: Perfect Match

**Input Track:**
- Name: "Bohemian Rhapsody"
- Artist: "Queen"
- Duration: 354s

**YouTube Result:**
- Title: "Queen - Bohemian Rhapsody (Official Video)"
- Uploader: "Queen Official"
- Duration: 355s

**Similarity Score:**
- Title: 0.95 (very similar)
- Artist: 0.90 (Queen matches Queen Official)
- Duration: 0.98 (1 second difference)
- **Total: 0.93 (93%)** ✅ Accepted

### Example 2: Good Match

**Input Track:**
- Name: "Blinding Lights"
- Artist: "The Weeknd"
- Duration: 200s

**YouTube Result:**
- Title: "The Weeknd - Blinding Lights (Audio)"
- Uploader: "TheWeekndVEVO"
- Duration: 201s

**Similarity Score:**
- Title: 0.85
- Artist: 0.75 (partial match)
- Duration: 0.99
- **Total: 0.83 (83%)** ✅ Accepted

### Example 3: Poor Match (Rejected)

**Input Track:**
- Name: "Let It Be"
- Artist: "The Beatles"
- Duration: 243s

**YouTube Result:**
- Title: "Let It Be - Cover by John Smith"
- Uploader: "John Smith"
- Duration: 189s

**Similarity Score:**
- Title: 0.60 (contains title but has extra words)
- Artist: 0.20 (completely different)
- Duration: 0.55 (54 seconds difference)
- **Total: 0.48 (48%)** ❌ Rejected

## Troubleshooting

### Stream Not Found

**Possible Causes:**
1. Track has unusual characters in name
2. Track is too new/obscure
3. YouTube/Piped/Invidious are all down
4. Artist name doesn't match YouTube channel name

**Solutions:**
```dart
// Try simplifying the search query
String _buildSimpleQuery(Track track) {
  // Remove special characters
  final cleanName = track.name.replaceAll(RegExp(r'[^\w\s]'), '');
  final cleanArtist = track.artistName.replaceAll(RegExp(r'[^\w\s]'), '');
  return '$cleanName $cleanArtist';
}
```

### Low Quality Streams

**Solution:**
```dart
// Filter for high-quality streams only
final highQualityAudio = manifest.audioOnly
    .where((s) => s.bitrate.kiloBitsPerSecond >= 192)
    .reduce((a, b) => a.bitrate > b.bitrate ? a : b);
```

### Rate Limiting

**Solution:**
```dart
// Add delays between requests
await Future.delayed(Duration(milliseconds: 500));
```

---

This component is the heart of OwnTune, enabling seamless playback of Spotify tracks through alternative audio sources!
