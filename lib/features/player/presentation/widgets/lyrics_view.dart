import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/track.dart';
import '../../../../core/providers/audio_providers.dart';
import '../../../../core/services/lyrics_service.dart';

class LyricsView extends ConsumerWidget {
  final Track track;
  final Duration position;

  const LyricsView({
    super.key,
    required this.track,
    required this.position,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lyricsAsync = ref.watch(lyricsProvider(track));

    return lyricsAsync.when(
      data: (lyricsResult) {
        if (lyricsResult == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lyrics_outlined,
                  size: 64,
                  color: Colors.white38,
                ),
                const SizedBox(height: 16),
                Text(
                  'No lyrics available',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white70,
                      ),
                ),
              ],
            ),
          );
        }

        if (lyricsResult.hasSyncedLyrics) {
          return _buildSyncedLyrics(context, lyricsResult);
        } else if (lyricsResult.hasPlainLyrics) {
          return _buildPlainLyrics(context, lyricsResult);
        } else {
          return const Center(child: Text('No lyrics available'));
        }
      },
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load lyrics',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncedLyrics(BuildContext context, LyricsResult lyricsResult) {
    final lines = lyricsResult.parsedLyrics;

    if (lines.isEmpty) {
      return const Center(child: Text('No lyrics available'));
    }

    // Find current line index
    int currentIndex = 0;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].timestamp <= position) {
        currentIndex = i;
      } else {
        break;
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      itemCount: lines.length,
      itemBuilder: (context, index) {
        final line = lines[index];
        final isCurrent = index == currentIndex;
        final isPassed = index < currentIndex;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontSize: isCurrent ? 28 : 20,
              fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
              color: isCurrent
                  ? Colors.white
                  : isPassed
                      ? Colors.white54
                      : Colors.white70,
              height: 1.5,
            ),
            child: Text(
              line.text,
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlainLyrics(BuildContext context, LyricsResult lyricsResult) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Text(
        lyricsResult.plainLyrics ?? '',
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              height: 1.8,
              color: Colors.white70,
            ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
