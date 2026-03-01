import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../../../core/providers/audio_providers.dart';

class PlayerControls extends ConsumerWidget {
  const PlayerControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioService = ref.read(audioPlayerServiceProvider);
    final isPlaying = ref.watch(playingStateProvider).value ?? false;
    final repeatMode = ref.watch(repeatModeProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          // Top row: Shuffle and Repeat
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: Icon(
                  Icons.shuffle,
                  color: ref.watch(shuffleModeProvider)
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white70,
                ),
                onPressed: () {
                  final isShuffled = ref.read(shuffleModeProvider);
                  ref.read(shuffleModeProvider.notifier).state = !isShuffled;
                  if (!isShuffled) {
                    audioService.shuffleQueue();
                  }
                },
              ),
              IconButton(
                icon: Icon(
                  repeatMode == LoopMode.off
                      ? Icons.repeat
                      : repeatMode == LoopMode.all
                          ? Icons.repeat
                          : Icons.repeat_one,
                  color: repeatMode != LoopMode.off
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white70,
                ),
                onPressed: () {
                  LoopMode newMode;
                  switch (repeatMode) {
                    case LoopMode.off:
                      newMode = LoopMode.all;
                      break;
                    case LoopMode.all:
                      newMode = LoopMode.one;
                      break;
                    case LoopMode.one:
                      newMode = LoopMode.off;
                      break;
                  }
                  ref.read(repeatModeProvider.notifier).state = newMode;
                  audioService.setLoopMode(newMode);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Main playback controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Previous
              IconButton(
                icon: const Icon(Icons.skip_previous),
                iconSize: 48,
                onPressed: audioService.hasPrevious
                    ? () => audioService.playPrevious()
                    : null,
              ),

              const SizedBox(width: 24),

              // Play/Pause
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.primary,
                ),
                child: IconButton(
                  icon: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                    size: 40,
                    color: Colors.white,
                  ),
                  onPressed: () => audioService.togglePlayPause(),
                ),
              ),

              const SizedBox(width: 24),

              // Next
              IconButton(
                icon: const Icon(Icons.skip_next),
                iconSize: 48,
                onPressed: audioService.hasNext
                    ? () => audioService.playNext()
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
