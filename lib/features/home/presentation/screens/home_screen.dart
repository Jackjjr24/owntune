import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/providers/audio_providers.dart';
import '../../../../core/models/track.dart';
import '../../../../core/models/playlist.dart';
import '../../../library/presentation/screens/playlist_detail_screen.dart';
import '../../../library/presentation/widgets/import_playlist_dialog.dart';
import '../widgets/track_list_tile.dart';
import '../widgets/now_playing_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedTab = 0; // 0 = Library, 1 = Local

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  Future<void> _playTrack(Track track) async {
    final audioService = ref.read(audioPlayerServiceProvider);
    await audioService.playTrack(track);
  }

  Future<void> _playTracksFromIndex(List<Track> tracks, int index) async {
    final audioService = ref.read(audioPlayerServiceProvider);
    await audioService.setQueueAndPlay(tracks, startIndex: index);
  }

  @override
  Widget build(BuildContext context) {
    final userAuthState = ref.watch(userAuthStateProvider);
    
    // Use combinedSearchProvider when searching, otherwise use specific providers
    final searchResults = _searchQuery.isNotEmpty
        ? ref.watch(combinedSearchProvider(_searchQuery))
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('OwnTune'),
        actions: [
          IconButton(
            icon: const Icon(Icons.library_music),
            onPressed: () {
              Navigator.of(context).pushNamed('/library');
            },
            tooltip: 'Your Library',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // TODO: Navigate to settings
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(
                    Icons.music_note,
                    size: 48,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'OwnTune',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  userAuthState.whenOrNull(
                    data: (isAuthenticated) => Text(
                      isAuthenticated ? 'Logged In' : 'Not Logged In',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                  ) ?? const SizedBox.shrink(),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              selected: true,
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.library_music),
              title: const Text('Your Library'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/library');
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.folder),
              title: const Text('Local Music'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedTab = 1;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to settings
              },
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search for songs, artists...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withOpacity(0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Tab Selector (only show when not searching)
          if (_searchQuery.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(
                          value: 0,
                          label: Text('Library'),
                          icon: Icon(Icons.library_music),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text('Local'),
                          icon: Icon(Icons.phone_android),
                        ),
                      ],
                      selected: {_selectedTab},
                      onSelectionChanged: (Set<int> newSelection) {
                        setState(() {
                          _selectedTab = newSelection.first;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),

          // Content Area
          Expanded(
            child: searchResults == null
                ? (_selectedTab == 0 ? _buildLibraryView() : _buildLocalMusic())
                : searchResults.when(
                    data: (tracks) => _buildSearchResults(tracks),
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (error, stack) => Center(
                      child: Text('Error: $error'),
                    ),
                  ),
          ),

          // Now Playing Bar
          const NowPlayingBar(),
        ],
      ),
    );
  }

  Widget _buildLibraryView() {
    final playlistsAsync = ref.watch(allPlaylistsProvider);

    return playlistsAsync.when(
      data: (playlists) {
        return CustomScrollView(
          slivers: [
            // Import Button Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YouTube Music Library',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _showImportDialog,
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('Import Playlist from YouTube Music'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Playlists Grid/List
            if (playlists.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.playlist_add,
                        size: 80,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No playlists yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 48.0),
                        child: Text(
                          'Import your playlists from YouTube Music to start listening',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final playlist = playlists[index];
                      return _buildPlaylistCard(playlist);
                    },
                    childCount: playlists.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: 80), // Bottom padding for now playing bar
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              Text(
                'Error loading library',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  ref.invalidate(allPlaylistsProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistCard(Playlist playlist) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlaylistDetailScreen(playlist: playlist),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Playlist Cover
            AspectRatio(
              aspectRatio: 1,
              child: playlist.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: playlist.imageUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[800],
                        child: const Icon(
                          Icons.music_note,
                          size: 48,
                          color: Colors.white54,
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.grey[800],
                      child: const Icon(
                        Icons.music_note,
                        size: 48,
                        color: Colors.white54,
                      ),
                    ),
            ),
            // Playlist Info
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    playlist.name,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${playlist.totalTracks} songs',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[400],
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showImportDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const ImportPlaylistDialog(),
    );

    if (result == true) {
      // Refresh playlists
      ref.invalidate(allPlaylistsProvider);
      ref.invalidate(importedPlaylistsProvider);
    }
  }

  Widget _buildSearchResults(List<Track> tracks) {
    if (tracks.isEmpty) {
      return Center(
        child: Text(
          'No results found',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
    }

    return ListView.builder(
      itemCount: tracks.length,
      itemBuilder: (context, index) {
        final track = tracks[index];
        return TrackListTile(
          track: track,
          onTap: () => _playTracksFromIndex(tracks, index),
          onMoreTap: () {
            // TODO: Show bottom sheet with options
          },
          trailing: track.isLocal
              ? const Icon(Icons.phone_android, size: 16)
              : null,
        );
      },
    );
  }

  Widget _buildLocalMusic() {
    final permissionState = ref.watch(localMusicPermissionProvider);
    
    return permissionState.when(
      data: (hasPermission) {
        if (!hasPermission) {
          return _buildPermissionRequest();
        }
        
        final localTracksAsync = ref.watch(localTracksProvider);
        return localTracksAsync.when(
          data: (tracks) {
            if (tracks.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.music_off,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No local music found',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Download some music to your device',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    '${tracks.length} songs on your device',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: tracks.length,
                    itemBuilder: (context, index) {
                      final track = tracks[index];
                      return TrackListTile(
                        track: track,
                        onTap: () => _playTracksFromIndex(tracks, index),
                        onMoreTap: () {
                          // TODO: Show bottom sheet with options
                        },
                        trailing: const Icon(Icons.phone_android, size: 16),
                      );
                    },
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Text('Error loading local music: $error'),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => _buildPermissionRequest(),
    );
  }

  Widget _buildPermissionRequest() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.storage,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Permission Required',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'OwnTune needs access to your device storage to find and play your local music files.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () async {
              final service = ref.read(localMusicServiceProvider);
              final granted = await service.requestPermission();
              
              if (granted) {
                // Refresh providers
                ref.invalidate(localMusicPermissionProvider);
                ref.invalidate(localTracksProvider);
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Permission denied. Please grant storage access in Settings.'),
                      duration: Duration(seconds: 4),
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.check_circle),
            label: const Text('Grant Permission'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}
