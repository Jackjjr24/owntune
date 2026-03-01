import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/providers/audio_providers.dart';
import '../../../../core/models/playlist.dart';
import '../../../../core/services/spotify_auth_service.dart';
import 'playlist_detail_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      final authService = SpotifyAuthService();
      await authService.logout();
      
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAuthState = ref.watch(userAuthStateProvider);
    final userProfile = ref.watch(userProfileProvider);

    return userAuthState.when(
      data: (isAuthenticated) {
        if (!isAuthenticated) {
          return _buildNotLoggedIn();
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Your Library'),
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Playlists'),
                Tab(text: 'Liked Songs'),
                Tab(text: 'Top Tracks'),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: _logout,
                tooltip: 'Logout',
              ),
            ],
          ),
          body: Column(
            children: [
              // User Profile Header
              userProfile.when(
                data: (profile) {
                  if (profile == null) return const SizedBox.shrink();
                  
                  return Container(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundImage: profile['images'] != null &&
                                  (profile['images'] as List).isNotEmpty
                              ? CachedNetworkImageProvider(
                                  profile['images'][0]['url'],
                                )
                              : null,
                          child: profile['images'] == null ||
                                  (profile['images'] as List).isEmpty
                              ? const Icon(Icons.person, size: 30)
                              : null,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile['display_name'] ?? 'User',
                                style: Theme.of(context).textTheme.displaySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                profile['email'] ?? '',
                                style: Theme.of(context).textTheme.bodyMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),

              // Tab Views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPlaylistsTab(),
                    _buildLikedSongsTab(),
                    _buildTopTracksTab(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _buildNotLoggedIn(),
    );
  }

  Widget _buildNotLoggedIn() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Library'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.library_music,
                size: 80,
                color: Colors.white38,
              ),
              const SizedBox(height: 24),
              Text(
                'Login Required',
                style: Theme.of(context).textTheme.displaySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Login with Spotify to access your playlists and liked songs',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushReplacementNamed('/login');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                child: const Text('Login with Spotify'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistsTab() {
    final playlistsAsync = ref.watch(userPlaylistsProvider);

    return playlistsAsync.when(
      data: (playlists) {
        if (playlists.isEmpty) {
          return Center(
            child: Text(
              'No playlists found',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(userPlaylistsProvider);
          },
          child: ListView.builder(
            itemCount: playlists.length,
            itemBuilder: (context, index) {
              final playlist = playlists[index];
              return _buildPlaylistTile(playlist);
            },
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Text('Error loading playlists: $error'),
      ),
    );
  }

  Widget _buildPlaylistTile(Playlist playlist) {
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: playlist.imageUrl != null
            ? CachedNetworkImage(
                imageUrl: playlist.imageUrl!,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Container(
                  width: 56,
                  height: 56,
                  color: Colors.grey[800],
                  child: const Icon(Icons.playlist_play),
                ),
              )
            : Container(
                width: 56,
                height: 56,
                color: Colors.grey[800],
                child: const Icon(Icons.playlist_play),
              ),
      ),
      title: Text(
        playlist.name,
        style: Theme.of(context).textTheme.bodyLarge,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${playlist.totalTracks} tracks',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PlaylistDetailScreen(playlist: playlist),
          ),
        );
      },
    );
  }

  Widget _buildLikedSongsTab() {
    final likedSongsAsync = ref.watch(userLikedSongsProvider);

    return likedSongsAsync.when(
      data: (tracks) {
        if (tracks.isEmpty) {
          return Center(
            child: Text(
              'No liked songs found',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(userLikedSongsProvider);
          },
          child: ListView.builder(
            itemCount: tracks.length,
            itemBuilder: (context, index) {
              final track = tracks[index];
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: track.albumArtUrl != null
                      ? CachedNetworkImage(
                          imageUrl: track.albumArtUrl!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 56,
                          height: 56,
                          color: Colors.grey[800],
                          child: const Icon(Icons.music_note),
                        ),
                ),
                title: Text(track.name),
                subtitle: Text(track.artistName),
                trailing: Text(track.displayDuration),
                onTap: () async {
                  final audioService = ref.read(audioPlayerServiceProvider);
                  await audioService.setQueueAndPlay(tracks, startIndex: index);
                },
              );
            },
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Text('Error loading liked songs: $error'),
      ),
    );
  }

  Widget _buildTopTracksTab() {
    final topTracksAsync = ref.watch(userTopTracksProvider('medium_term'));

    return topTracksAsync.when(
      data: (tracks) {
        if (tracks.isEmpty) {
          return Center(
            child: Text(
              'No top tracks found',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(userTopTracksProvider);
          },
          child: ListView.builder(
            itemCount: tracks.length,
            itemBuilder: (context, index) {
              final track = tracks[index];
              return ListTile(
                leading: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${index + 1}',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: track.albumArtUrl != null
                          ? CachedNetworkImage(
                              imageUrl: track.albumArtUrl!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 56,
                              height: 56,
                              color: Colors.grey[800],
                              child: const Icon(Icons.music_note),
                            ),
                    ),
                  ],
                ),
                title: Text(track.name),
                subtitle: Text(track.artistName),
                trailing: Text(track.displayDuration),
                onTap: () async {
                  final audioService = ref.read(audioPlayerServiceProvider);
                  await audioService.setQueueAndPlay(tracks, startIndex: index);
                },
              );
            },
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Text('Error loading top tracks: $error'),
      ),
    );
  }
}
