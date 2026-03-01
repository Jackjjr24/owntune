# OwnTune 🎵

A cross-platform music streaming app built with Flutter that uses Spotify metadata and streams audio from YouTube/Piped/Invidious. Enjoy your favorite music ad-free with synced lyrics!

## ✨ Features

- **Ad-Free Streaming**: Stream music directly from YouTube, Piped, or Invidious with no ads
- **Spotify Integration**: Login with Spotify to sync your library and playlists
- **Smart Search**: Fuzzy matching algorithm to find the exact song you want
- **Synced Lyrics**: Time-synchronized lyrics from LRCLib API
- **Offline Mode**: Download songs with embedded metadata
- **Beautiful UI**: Modern glassmorphism design with dynamic accent colors based on album art
- **Cross-Platform**: Works on Android, iOS, Windows, macOS, and Linux

## 🏗️ Architecture

### Metadata Layer
- Uses **Spotify Web API** to fetch:
  - Song details (title, artist, album, duration)
  - User playlists and library
  - Album artwork
  - Artist information

### Audio Streaming Layer
- **YouTube Audio Provider** with fallback to Piped/Invidious
- Uses `youtube_explode_dart` to extract direct audio stream URLs
- Intelligent fuzzy search matching to ensure correct song selection
- High-performance playback with `just_audio`

### State Management
- **Riverpod** for reactive state management
- Clean separation of concerns with providers
- Efficient state updates for smooth UI experience

## 📁 Project Structure

```
owntune/
├── lib/
│   ├── main.dart                          # App entry point
│   ├── core/
│   │   ├── app.dart                       # Main app widget
│   │   ├── config/
│   │   │   └── app_config.dart           # App configuration
│   │   ├── models/
│   │   │   ├── track.dart                # Track model
│   │   │   ├── playlist.dart             # Playlist model
│   │   │   └── audio_stream.dart         # Audio stream result
│   │   ├── services/
│   │   │   ├── spotify_service.dart      # Spotify API integration
│   │   │   ├── youtube_audio_provider.dart # YouTube audio extraction
│   │   │   ├── audio_player_service.dart  # Audio playback management
│   │   │   └── lyrics_service.dart       # Lyrics fetching
│   │   └── providers/
│   │       └── audio_providers.dart      # Riverpod providers
│   ├── features/
│   │   ├── auth/
│   │   │   └── presentation/
│   │   │       └── screens/
│   │   │           └── splash_screen.dart
│   │   ├── home/
│   │   │   └── presentation/
│   │   │       ├── screens/
│   │   │       │   └── home_screen.dart
│   │   │       └── widgets/
│   │   │           ├── track_list_tile.dart
│   │   │           └── now_playing_bar.dart
│   │   └── player/
│   │       └── presentation/
│   │           ├── screens/
│   │           │   └── player_screen.dart
│   │           └── widgets/
│   │               ├── player_controls.dart
│   │               └── lyrics_view.dart
│   └── shared/
│       └── theme/
│           └── app_theme.dart            # App theming
└── pubspec.yaml
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (>= 3.0.0)
- Dart SDK (>= 3.0.0)
- Spotify Developer Account

### Step 1: Clone the Repository

```bash
cd owntune
```

### Step 2: Install Dependencies

```bash
flutter pub get
```

### Step 3: Configure Spotify API

1. Go to [Spotify Developer Dashboard](https://developer.spotify.com/dashboard)
2. Create a new app
3. Note down your **Client ID** and **Client Secret**
4. Add redirect URI: `owntune://callback`
5. Open `lib/core/config/app_config.dart` and replace the placeholders:
   ```dart
   spotifyClientId = box.get(
     'spotify_client_id',
     defaultValue: 'YOUR_SPOTIFY_CLIENT_ID',  // ← Replace with your Client ID
   );
   
   spotifyClientSecret = box.get(
     'spotify_client_secret',
     defaultValue: 'YOUR_SPOTIFY_CLIENT_SECRET',  // ← Replace with your Client Secret
   );
   ```

**Important:** Never commit your API keys to a public repository!

### Step 4: Run the App

```bash
# For Android
flutter run -d android

# For iOS
flutter run -d ios

# For Windows
flutter run -d windows

# For Web
flutter run -d chrome
```

## 🎯 Key Components

### 1. YouTube Audio Provider (`youtube_audio_provider.dart`)

The core component that handles:
- Searching YouTube for tracks based on Spotify metadata
- Fuzzy matching algorithm using Levenshtein distance
- Extracting audio-only streams with `youtube_explode_dart`
- Fallback to Piped/Invidious instances if YouTube fails
- Quality selection (low/medium/high)

**Key Methods:**
```dart
Future<AudioStreamResult?> getAudioStream(Track track)
```

### 2. Audio Player Service (`audio_player_service.dart`)

Manages playback with features:
- Play, pause, seek, skip
- Queue management
- Shuffle and repeat modes
- Volume control
- Automatic next track playback

### 3. Spotify Service (`spotify_service.dart`)

Handles Spotify API integration:
- Authentication (Client Credentials Flow)
- Track search
- Playlist retrieval
- Recommendations

### 4. Lyrics Service (`lyrics_service.dart`)

Fetches synchronized lyrics from LRCLib:
- Time-synced lyrics parsing
- Plain lyrics fallback
- Automatic highlighting during playback

## 📱 Usage

### Search for Music

1. Open the app
2. Use the search bar to find songs, artists, or albums
3. Tap on a track to start playing

### View Lyrics

1. While a song is playing, tap the player bar at the bottom
2. In the full-screen player, tap the lyrics icon
3. Watch as lyrics sync with the music

### Manage Queue

1. Tap the queue icon in the player
2. Add, remove, or reorder tracks
3. Enable shuffle or repeat modes

### Offline Mode

1. Long-press on a track
2. Select "Download"
3. Access downloaded tracks from the Library tab

## 🔧 Configuration

### Customize Audio Sources

Edit `lib/core/config/app_config.dart` to change Piped/Invidious instances:

```dart
static const List<String> pipedInstances = [
  'https://pipedapi.kavin.rocks',
  'https://your-custom-instance.com',
];
```

### Adjust Search Matching

Modify the similarity threshold in `youtube_audio_provider.dart`:

```dart
// Return only if score is above threshold (default: 60%)
return bestScore > 0.6 ? bestVideo : null;
```

## 🛠️ Dependencies

### Core Dependencies
- `flutter_riverpod` - State management
- `just_audio` - High-performance audio playback
- `youtube_explode_dart` - YouTube audio extraction
- `spotify` - Spotify API integration
- `dio` - HTTP client for API calls
- `hive` - Local storage

### UI Dependencies
- `cached_network_image` - Image caching
- `glassmorphism` - Modern UI effects
- `palette_generator` - Dynamic color extraction

### Utility Dependencies
- `lyrics` - Lyrics parsing
- `audiotagger` - Metadata embedding
- `permission_handler` - Permissions management

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## ⚠️ Disclaimer

This app is for educational purposes only. Please respect copyright laws and support artists by using official streaming services when possible.

## 📄 License

This project is licensed under the MIT License.

## 🙏 Acknowledgments

- Inspired by [Spotube](https://github.com/KRTirtho/spotube)
- Spotify Web API
- YouTube, Piped, and Invidious communities
- LRCLib for lyrics

## 📞 Support

If you encounter any issues or have questions:
1. Check the [Issues](https://github.com/yourusername/owntune/issues) page
2. Create a new issue with detailed information
3. Join our community discussions

---

**Built with ❤️ using Flutter**
