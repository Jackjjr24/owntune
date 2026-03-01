# OwnTune Setup Guide

## Quick Start Guide for Spotify API Setup

### 1. Create Spotify Developer Account

1. Visit [Spotify Developer Dashboard](https://developer.spotify.com/dashboard)
2. Log in with your Spotify account (or create one if you don't have it)
3. Click on **"Create an App"**

### 2. Configure Your Spotify App

**App Settings:**
- **App Name**: OwnTune (or any name you prefer)
- **App Description**: Personal music streaming app
- **Website**: Leave blank or add your GitHub repo
- **Redirect URIs**: Add these:
  - `owntune://callback` (for mobile)
  - `http://localhost:8888/callback` (for desktop/web)

### 3. Get Your Credentials

After creating the app:
1. Click on **"Settings"** button
2. You'll see:
   - **Client ID** (copy this)
   - **Client Secret** (click "View client secret" and copy)

### 4. Add Credentials to App

**Option A: Through App Settings (Recommended)**
1. Run the app
2. Go to Settings
3. Enter your Client ID and Client Secret
4. Click Save

**Option B: Manually Edit Config File**
1. Open `lib/core/config/app_config.dart`
2. Replace the placeholder values:

```dart
spotifyClientId = 'YOUR_ACTUAL_CLIENT_ID_HERE';
spotifyClientSecret = 'YOUR_ACTUAL_CLIENT_SECRET_HERE';
```

### 5. First Run

```bash
# Make sure you're in the project directory
cd owntune

# Get dependencies
flutter pub get

# Run the app
flutter run
```

## Platform-Specific Setup

### Android

1. No additional setup required for basic functionality
2. For downloads, the app will request storage permissions automatically

### iOS

1. Update `ios/Runner/Info.plist` if needed for permissions
2. Minimum iOS version: 12.0

### Windows

1. No additional setup required
2. Minimum Windows version: Windows 10

### Linux

1. Install required dependencies:
```bash
sudo apt-get install libsecret-1-dev libjsoncpp-dev
```

### Web

1. Enable CORS if needed
2. Some features may be limited (like downloads)

## Troubleshooting

### Issue: "Spotify authentication failed"

**Solution:**
- Verify your Client ID and Client Secret are correct
- Make sure there are no extra spaces
- Check that your Spotify app is not in development mode restrictions

### Issue: "Cannot find audio for track"

**Solution:**
- The track might not be available on YouTube
- Try a different track
- Check your internet connection

### Issue: "Lyrics not loading"

**Solution:**
- Lyrics might not be available for all songs
- LRCLib API might be temporarily down
- Check internet connection

### Issue: Flutter build fails

**Solution:**
```bash
# Clean the build
flutter clean

# Get dependencies again
flutter pub get

# Run pub upgrade
flutter pub upgrade

# Try running again
flutter run
```

## Features Overview

### ✅ Currently Working
- Search for tracks via Spotify API
- Play audio from YouTube/Piped/Invidious
- View synchronized lyrics
- Queue management
- Shuffle and repeat modes
- Beautiful glassmorphic UI

### 🚧 Coming Soon
- Playlist creation and management
- Download for offline playback
- User authentication with Spotify OAuth
- Recommendations based on listening history
- Desktop tray integration
- Last.fm scrobbling

## API Rate Limits

### Spotify API
- **Rate Limit**: ~180 requests per minute
- **Tip**: The app caches responses to minimize API calls

### YouTube (via youtube_explode_dart)
- **Rate Limit**: Generally unlimited for reasonable use
- **Fallback**: Automatically switches to Piped/Invidious if YouTube fails

### LRCLib
- **Rate Limit**: No official limit, but please use responsibly
- **Caching**: Lyrics are cached after first fetch

## Performance Tips

1. **Enable caching**: Already enabled by default
2. **Use WiFi**: Streaming uses data; downloads are better on WiFi
3. **Close unused apps**: For smooth playback on mobile
4. **Clear cache**: If the app becomes slow, clear cache from settings

## Privacy & Data

**What data is collected?**
- None! This app doesn't collect any personal data
- All data is stored locally using Hive

**What data is sent to third parties?**
- Spotify: Only search queries and authentication
- YouTube/Piped/Invidious: Only track search queries
- LRCLib: Only track name and artist for lyrics

**Is it safe?**
- Yes! The app is open source
- No analytics or tracking
- No ads or monetization

## Advanced Configuration

### Custom Piped Instance

Edit `lib/core/config/app_config.dart`:

```dart
static const List<String> pipedInstances = [
  'https://your-instance.com',
  'https://pipedapi.kavin.rocks',
];
```

### Adjust Audio Quality

Edit `lib/core/services/youtube_audio_provider.dart`:

```dart
// In _searchYouTube method, change quality preference
final audioStream = manifest.audioOnly
    .where((s) => s.bitrate.kiloBitsPerSecond > 192) // High quality only
    .first;
```

### Change Theme Colors

Edit `lib/shared/theme/app_theme.dart`:

```dart
primary: const Color(0xFF1DB954), // Change to your preferred color
```

## Development

### Running in Debug Mode

```bash
flutter run --debug
```

### Building for Production

**Android:**
```bash
flutter build apk --release
```

**iOS:**
```bash
flutter build ios --release
```

**Windows:**
```bash
flutter build windows --release
```

**Linux:**
```bash
flutter build linux --release
```

## Getting Help

1. **Check the logs**: Run `flutter run` in terminal to see detailed logs
2. **GitHub Issues**: Report bugs or request features
3. **Community**: Join discussions in GitHub Discussions

## Legal Notice

This application is for personal use only. It uses:
- Spotify's metadata (under their Terms of Service)
- Public YouTube content (as allowed by their API)
- Open-source libraries (see LICENSE files)

Please respect copyright laws and support artists through official channels.

---

**Happy Listening! 🎵**
