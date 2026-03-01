import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import '../models/audio_stream.dart' as audio_stream;
import 'youtube_audio_provider.dart';
import 'audio_proxy_service.dart';
import 'audio_proxy_service.dart';

/// Audio Player Service - Manages playback using just_audio
class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  AudioPlayerService._internal() {
    _init();
  }
  
  final AudioPlayer _audioPlayer = AudioPlayer();
  final YouTubeAudioProvider _youtubeProvider = YouTubeAudioProvider();
  final AudioProxyService _proxyService = AudioProxyService();
  
  Track? _currentTrack;
  audio_stream.AudioStreamResult? _currentStream;
  List<Track> _queue = [];
  int _currentIndex = -1;
  
  // Getters
  AudioPlayer get player => _audioPlayer;
  Track? get currentTrack => _currentTrack;
  audio_stream.AudioStreamResult? get currentStream => _currentStream;
  List<Track> get queue => _queue;
  int get currentIndex => _currentIndex;
  bool get hasNext => _currentIndex < _queue.length - 1;
  bool get hasPrevious => _currentIndex > 0;
  
  // Streams
  Stream<Duration> get positionStream => _audioPlayer.positionStream;
  Stream<Duration?> get durationStream => _audioPlayer.durationStream;
  Stream<PlayerState> get playerStateStream => _audioPlayer.playerStateStream;
  Stream<bool> get playingStream => _audioPlayer.playingStream;
  
  void _init() {
    // Start the local proxy server for YouTube streams
    _proxyService.start();
    
    // Listen to playback completion and errors
    _audioPlayer.playerStateStream.listen((state) {
      if (kDebugMode) {
        print('🎵 Player state: ${state.processingState} | Playing: ${state.playing}');
      }
      
      if (state.processingState == ProcessingState.completed) {
        if (kDebugMode) {
          print('✓ Track completed, playing next...');
        }
        playNext();
      }
    });
    
    // Listen for playback errors
    _audioPlayer.playbackEventStream.listen(
      (event) {},
      onError: (Object e, StackTrace stackTrace) {
        if (kDebugMode) {
          print('❌ Playback error occurred: $e');
          print('Stack trace: $stackTrace');
        }
      },
    );
  }
  
  /// Play a track
  Future<bool> playTrack(Track track) async {
    try {
      if (kDebugMode) {
        print('Playing track: ${track.name}');
      }
      
      _currentTrack = track;
      
      // Check if this is a local file
      if (track.isLocal && track.localPath != null) {
        if (kDebugMode) {
          print('Playing local file: ${track.localPath}');
        }
        
        // Play local file using AudioSource.uri for content URIs
        // Content URIs (content://media/...) require AudioSource.uri, not setFilePath
        final audioSource = AudioSource.uri(
          Uri.parse(track.localPath!),
        );
        
        await _audioPlayer.setAudioSource(audioSource);
        await _audioPlayer.play();
        
        if (kDebugMode) {
          print('Now playing local: ${track.name}');
        }
        
        return true;
      }
      
      // Get audio stream from YouTube for Spotify tracks
      final stream = await _youtubeProvider.getAudioStream(track);
      
      if (stream == null) {
        if (kDebugMode) {
          print('Failed to get audio stream for: ${track.name}');
        }
        return false;
      }
      
      _currentStream = stream;
      
      if (kDebugMode) {
        print('✓ Audio stream obtained: ${stream.title}');
        print('  URL: ${stream.url.substring(0, 50)}...');
        print('  Quality: ${stream.quality.name}');
      }
      
      // Use proxy server for YouTube streams to add proper headers
      // This avoids 403 errors on Android
      String playbackUrl = stream.url;
      if (stream.url.contains('googlevideo.com')) {
        playbackUrl = _proxyService.getProxyUrl(stream.url);
        if (kDebugMode) {
          print('🔄 Using proxy URL for YouTube stream');
        }
      }
      
      // Set audio source
      final audioSource = AudioSource.uri(
        Uri.parse(playbackUrl),
        tag: {'title': stream.title, 'artist': stream.author},
      );
      
      if (kDebugMode) {
        print('⏳ Setting audio source...');
      }
      
      await _audioPlayer.setAudioSource(audioSource);
      
      if (kDebugMode) {
        print('▶️ Starting playback...');
      }
      
      // Start playing
      await _audioPlayer.play();
      
      if (kDebugMode) {
        print('✓ Now playing: ${stream.title}');
        print('  Player state: ${_audioPlayer.playerState.processingState}');
      }
      
      return true;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error playing track: $e');
        print('Stack trace: $stackTrace');
        
        // Provide more context about the error
        if (e.toString().contains('Unable to connect')) {
          print('⚠️  Network connection issue - check internet');
        } else if (e.toString().contains('403') || e.toString().contains('Forbidden')) {
          print('⚠️  YouTube blocked the request - trying fallback sources');
        } else if (e.toString().contains('404') || e.toString().contains('Not Found')) {
          print('⚠️  Stream URL not found or expired');
        }
      }
      
      // Try to play next track on error
      if (_queue.isNotEmpty && hasNext) {
        if (kDebugMode) {
          print('⏭️  Attempting to play next track...');
        }
        await playNext();
      }
      
      return false;
    }
  }
  
  /// Play/pause toggle
  Future<void> togglePlayPause() async {
    if (_audioPlayer.playing) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play();
    }
  }
  
  /// Pause playback
  Future<void> pause() async {
    await _audioPlayer.pause();
  }
  
  /// Resume playback
  Future<void> play() async {
    await _audioPlayer.play();
  }
  
  /// Stop playback
  Future<void> stop() async {
    await _audioPlayer.stop();
    _currentTrack = null;
    _currentStream = null;
  }
  
  /// Seek to position
  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }
  
  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    await _audioPlayer.setVolume(volume);
  }
  
  /// Set queue and play first track
  Future<void> setQueueAndPlay(List<Track> tracks, {int startIndex = 0}) async {
    _queue = tracks;
    _currentIndex = startIndex;
    
    if (tracks.isNotEmpty && startIndex < tracks.length) {
      await playTrack(tracks[startIndex]);
    }
  }
  
  /// Add track to queue
  void addToQueue(Track track) {
    _queue.add(track);
  }
  
  /// Add multiple tracks to queue
  void addAllToQueue(List<Track> tracks) {
    _queue.addAll(tracks);
  }
  
  /// Remove track from queue
  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length) {
      _queue.removeAt(index);
      
      // Adjust current index if needed
      if (index < _currentIndex) {
        _currentIndex--;
      } else if (index == _currentIndex) {
        // If current track is removed, stop playback
        stop();
        _currentIndex = -1;
      }
    }
  }
  
  /// Clear queue
  void clearQueue() {
    _queue.clear();
    _currentIndex = -1;
    stop();
  }
  
  /// Play next track in queue
  Future<void> playNext() async {
    if (hasNext) {
      _currentIndex++;
      await playTrack(_queue[_currentIndex]);
    } else {
      // Queue ended
      await stop();
    }
  }
  
  /// Play previous track in queue
  Future<void> playPrevious() async {
    if (hasPrevious) {
      _currentIndex--;
      await playTrack(_queue[_currentIndex]);
    }
  }
  
  /// Shuffle queue
  void shuffleQueue() {
    if (_queue.isEmpty) return;
    
    // Save current track
    final currentTrack = _currentIndex >= 0 && _currentIndex < _queue.length 
        ? _queue[_currentIndex] 
        : null;
    
    // Shuffle
    _queue.shuffle();
    
    // Find current track in shuffled queue
    if (currentTrack != null) {
      _currentIndex = _queue.indexOf(currentTrack);
    }
  }
  
  /// Set repeat mode
  Future<void> setLoopMode(LoopMode mode) async {
    await _audioPlayer.setLoopMode(mode);
  }
  
  /// Dispose resources
  Future<void> dispose() async {
    await _audioPlayer.dispose();
  }
}
