import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/track.dart';
import '../models/audio_stream.dart';
import 'youtube_audio_provider.dart';

/// Audio Player Service - Manages playback using just_audio
class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  AudioPlayerService._internal() {
    _init();
  }
  
  final AudioPlayer _audioPlayer = AudioPlayer();
  final YouTubeAudioProvider _youtubeProvider = YouTubeAudioProvider();
  
  Track? _currentTrack;
  AudioStreamResult? _currentStream;
  List<Track> _queue = [];
  int _currentIndex = -1;
  
  // Getters
  AudioPlayer get player => _audioPlayer;
  Track? get currentTrack => _currentTrack;
  AudioStreamResult? get currentStream => _currentStream;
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
    // Listen to playback completion
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        playNext();
      }
    });
  }
  
  /// Play a track
  Future<bool> playTrack(Track track) async {
    try {
      if (kDebugMode) {
        print('Playing track: ${track.name}');
      }
      
      _currentTrack = track;
      
      // Get audio stream from YouTube
      final stream = await _youtubeProvider.getAudioStream(track);
      
      if (stream == null) {
        if (kDebugMode) {
          print('Failed to get audio stream for: ${track.name}');
        }
        return false;
      }
      
      _currentStream = stream;
      
      // Set audio source
      await _audioPlayer.setUrl(stream.url);
      
      // Start playing
      await _audioPlayer.play();
      
      if (kDebugMode) {
        print('Now playing: ${stream.title}');
      }
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error playing track: $e');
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
