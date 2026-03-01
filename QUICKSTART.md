# 🚀 OwnTune Quick Start Guide

Get your music streaming app running in 5 minutes!

## Step 1: Install Flutter (Skip if already installed)

### Windows
```powershell
# Download Flutter SDK from flutter.dev
# Extract to C:\flutter
# Add to PATH: C:\flutter\bin

# Verify installation
flutter doctor
```

### macOS/Linux
```bash
# Download and extract Flutter SDK
git clone https://github.com/flutter/flutter.git -b stable
export PATH="$PATH:`pwd`/flutter/bin"

# Verify installation
flutter doctor
```

## Step 2: Get Spotify API Credentials (2 minutes)

1. Go to: **https://developer.spotify.com/dashboard**
2. Click **"Create an App"**
3. Fill in:
   - App Name: `OwnTune`
   - Description: `Personal music app`
4. Click **"Settings"** → Copy:
   - ✅ **Client ID**
   - ✅ **Client Secret**
5. Add Redirect URI: `owntune://callback`

## Step 3: Set Up Project (1 minute)

```powershell
# Navigate to project
cd c:\Users\jjrja\OneDrive\Desktop\owntune

# Install dependencies
flutter pub get

# This will download all required packages
```

## Step 4: Add Your Credentials (30 seconds)

Open `lib\core\config\app_config.dart` and replace:

```dart
spotifyClientId = 'YOUR_SPOTIFY_CLIENT_ID';      // ← Paste your Client ID
spotifyClientSecret = 'YOUR_SPOTIFY_CLIENT_SECRET'; // ← Paste your Client Secret
```

**OR** run the app and enter them in Settings later!

## Step 5: Run the App! 🎉

### For Android/iOS
```powershell
# Connect your device or start emulator
flutter devices

# Run the app
flutter run
```

### For Windows Desktop
```powershell
flutter run -d windows
```

### For Web
```powershell
flutter run -d chrome
```

## First Use

1. **Wait for splash screen** (app authenticates with Spotify)
2. **Search for a song** in the search bar
3. **Tap a track** to play it
4. **Enjoy ad-free music!** 🎵

## Common Issues & Quick Fixes

### ❌ "Spotify authentication failed"
**Fix**: Check your Client ID and Secret in `app_config.dart`

### ❌ "Cannot find audio stream"
**Fix**: 
- Check internet connection
- Track might not be on YouTube (try another song)

### ❌ Build errors
**Fix**:
```powershell
flutter clean
flutter pub get
flutter run
```

### ❌ "SDK version error"
**Fix**: Make sure Flutter SDK is 3.0+
```powershell
flutter upgrade
```

## Pro Tips 💡

### 1. Search Tips
- Use exact song names for best results
- Include artist name for accuracy
- Example: `"Bohemian Rhapsody Queen"`

### 2. Player Controls
- ⏯️ Play/Pause: Tap the play button
- ⏭️ Skip: Use skip buttons
- 🔀 Shuffle: Tap shuffle icon
- 🔁 Repeat: Tap repeat icon

### 3. View Lyrics
- Open full player (tap mini player bar)
- Tap the lyrics icon (top right)
- Lyrics auto-scroll with song!

### 4. Queue Management
- Search results become your queue
- Tracks play in order
- Enable shuffle for random play

## What Works Out of the Box

✅ Search for any song  
✅ Play audio from YouTube/Piped/Invidious  
✅ View synchronized lyrics  
✅ Queue management  
✅ Shuffle & repeat modes  
✅ Beautiful glassmorphic UI  
✅ Dynamic colors from album art  

## What You Can Add Later

🔧 Download for offline playback  
🔧 Create custom playlists  
🔧 Spotify user authentication  
🔧 Last.fm scrobbling  

## File Structure Quick Reference

```
owntune/
├── lib/
│   ├── main.dart                    ← App starts here
│   ├── core/
│   │   ├── config/
│   │   │   └── app_config.dart     ← ADD YOUR CREDENTIALS HERE
│   │   └── services/
│   │       └── youtube_audio_provider.dart  ← Magic happens here
│   └── features/
│       ├── home/                    ← Search screen
│       └── player/                  ← Player screen
└── pubspec.yaml                     ← Dependencies
```

## Testing Different Platforms

### Android
```powershell
flutter run -d android
```

### iOS (Mac only)
```bash
flutter run -d ios
```

### Windows Desktop
```powershell
flutter run -d windows
```

### Linux Desktop
```bash
flutter run -d linux
```

### Web Browser
```powershell
flutter run -d chrome
```

## Build for Production

### Android APK
```powershell
flutter build apk --release
# Output: build\app\outputs\flutter-apk\app-release.apk
```

### Windows Desktop
```powershell
flutter build windows --release
# Output: build\windows\runner\Release\
```

## Performance Optimization

### First Launch
- App downloads packages on first run
- May take 30-60 seconds
- Subsequent launches are instant

### Streaming Quality
- Auto-selects best available quality
- Usually 128-192 kbps (high quality)
- Same as Spotify Premium quality!

## Privacy Features

✅ No data collection  
✅ No analytics or tracking  
✅ All data stored locally  
✅ Open source  
✅ No ads ever  

## Getting Help

1. **Check logs**: Look at terminal output for errors
2. **Read docs**: 
   - [README.md](README.md) - Full documentation
   - [SETUP_GUIDE.md](SETUP_GUIDE.md) - Detailed setup
   - [AUDIO_PROVIDER_GUIDE.md](AUDIO_PROVIDER_GUIDE.md) - How streaming works
3. **GitHub Issues**: Report bugs or request features

## Keyboard Shortcuts (Desktop)

- `Space` - Play/Pause (coming soon)
- `→` - Skip forward (coming soon)
- `←` - Skip backward (coming soon)
- `↑` - Volume up (coming soon)
- `↓` - Volume down (coming soon)

## Development Mode

### Hot Reload
While app is running, press:
- `r` - Hot reload (instant UI updates)
- `R` - Hot restart (full restart)
- `q` - Quit

### Debug Console
```powershell
flutter run --debug
```
Shows detailed logs for troubleshooting.

## Want to Customize?

### Change Theme Color
Edit `lib\shared\theme\app_theme.dart`:
```dart
primary: const Color(0xFF1DB954), // Change this color!
```

### Add More Audio Sources
Edit `lib\core\config\app_config.dart`:
```dart
static const List<String> pipedInstances = [
  'https://your-custom-instance.com',  // Add here!
  'https://pipedapi.kavin.rocks',
];
```

### Adjust Search Matching
Edit `lib\core\services\youtube_audio_provider.dart`:
```dart
return bestScore > 0.6 ? bestVideo : null; // Change 0.6 to adjust sensitivity
```

## Success! 🎉

You now have a fully functional music streaming app that:
- ✅ Streams any song ad-free
- ✅ Shows synchronized lyrics
- ✅ Has a beautiful modern UI
- ✅ Works on all platforms

**Start searching and enjoy your music! 🎵**

---

**Need more help?** Check the other documentation files or create an issue on GitHub.

**Happy listening! 🎧**
