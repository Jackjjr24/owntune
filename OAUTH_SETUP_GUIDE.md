# OAuth 2.0 Setup Guide for OwnTune

This guide explains how to set up and test Spotify OAuth authentication in OwnTune.

## Overview

The app now supports full Spotify OAuth 2.0 authentication, allowing users to:
- Login with their Spotify account
- Access their personal playlists
- View their liked songs
- See their top tracks
- Access personalized recommendations

## What's Been Implemented

### 1. OAuth Service (`spotify_auth_service.dart`)
- **Authorization Code Flow** with state parameter for CSRF protection
- **Token Management**: Stores access tokens and refresh tokens securely in Hive
- **Automatic Token Refresh**: Refreshes expired tokens automatically
- **Logout Functionality**: Clears stored tokens

### 2. Deep Link Configuration
- **Android**: `AndroidManifest.xml` configured for `owntune://callback`
- **iOS**: `Info.plist` configured for custom URL scheme
- **Deep Link Handler**: Listens for OAuth callbacks in `app.dart`

### 3. User Interface
- **Login Screen**: Spotify-branded login button
- **Library Screen**: Displays user's playlists, liked songs, and top tracks
- **Playlist Detail Screen**: Shows tracks in a specific playlist
- **Home Screen**: Updated with library navigation

### 4. State Management
- **Riverpod Providers**: Reactive state management for user data
  - `userAuthStateProvider`: Stream of authentication status
  - `userPlaylistsProvider`: User's Spotify playlists
  - `userLikedSongsProvider`: User's liked songs
  - `userTopTracksProvider`: User's top tracks with time range
  - `userProfileProvider`: User profile information
  - `playlistTracksProvider`: Tracks for a specific playlist

## Spotify Developer Dashboard Setup

### Step 1: Verify Your App Settings

1. Go to [Spotify Developer Dashboard](https://developer.spotify.com/dashboard)
2. Log in with your Spotify account
3. Click on your app (or create one if you haven't)

### Step 2: Configure Redirect URI

**CRITICAL**: The redirect URI must match exactly what's in the code.

1. In your app settings, find "Redirect URIs"
2. Add: `owntune://callback`
3. Click "Save" at the bottom of the page

**Screenshot Reference**: Based on your screenshot, you already have `owntune://callback` configured correctly ✅

### Step 3: Note Your Credentials

Your credentials are already configured in `lib/core/config/app_config.dart`:
- **Client ID**: `d7e1ab7f09fe4fb7aa285dfe893e9b77`
- **Client Secret**: `e94433a200ce431bb9ab5f41b4db971e`
- **Redirect URI**: `owntune://callback`

### Step 4: Set App to Development Mode

For testing, your app can remain in "Development Mode" which allows up to 25 users.

## Testing the OAuth Flow

### Prerequisites

```bash
# Install dependencies
flutter pub get

# For Android
flutter run

# For iOS (requires Xcode)
flutter run -d ios
```

### Testing Steps

1. **Launch the App**
   - The splash screen will check if you're logged in
   - If not logged in, you'll be redirected to the login screen

2. **Tap "Login with Spotify"**
   - The app will open your browser
   - You'll see the Spotify authorization page
   - The URL will include your scopes:
     - `user-read-private`
     - `user-read-email`
     - `playlist-read-private`
     - `playlist-read-collaborative`
     - `user-library-read`
     - `user-top-read`

3. **Authorize the App**
   - Click "Agree" on the Spotify authorization page
   - The browser will redirect to `owntune://callback?code=...`
   - Your app should automatically open and handle the callback

4. **Verify Login Success**
   - You should be redirected to the home screen
   - Open the navigation drawer (hamburger icon)
   - Check that it shows "Logged In"

5. **Access Your Library**
   - Tap the library icon (top right) or use the drawer
   - Verify you can see:
     - Your Spotify playlists (Playlists tab)
     - Your liked songs (Liked Songs tab)
     - Your top tracks (Top Tracks tab)

6. **Play Content**
   - Tap any playlist to see its tracks
   - Tap any track to start playback
   - Verify audio plays correctly

## Architecture

### OAuth Flow Sequence

```
1. User taps "Login with Spotify"
   ↓
2. App builds authorization URL with state parameter
   ↓
3. Browser opens Spotify authorization page
   ↓
4. User authorizes the app
   ↓
5. Spotify redirects to owntune://callback?code=...&state=...
   ↓
6. Deep link handler catches the callback
   ↓
7. handleDeepLink() calls authService.handleCallback()
   ↓
8. App exchanges auth code for access token
   ↓
9. Tokens saved to Hive storage
   ↓
10. User redirected to home screen
```

### Token Management

```dart
// Access token stored in Hive 'auth' box
{
  'access_token': 'BQC...',
  'refresh_token': 'AQD...',
  'expires_at': 1234567890  // Unix timestamp
}

// Automatic refresh when token expires
if (expiresAt < DateTime.now().millisecondsSinceEpoch) {
  await refreshAccessToken();
}
```

### Dual Authentication Strategy

The `SpotifyService` uses a dual authentication strategy:

```dart
await _ensureAuthenticated(requireUser: false);
// Uses user token if available, falls back to client credentials

await _ensureAuthenticated(requireUser: true);
// Requires user token, throws exception if not available
```

- **Search**: Works with or without login (client credentials fallback)
- **User Playlists**: Requires user login
- **Liked Songs**: Requires user login
- **Top Tracks**: Requires user login

## Troubleshooting

### Issue: "Redirect URI Mismatch" Error

**Cause**: The redirect URI in your Spotify app doesn't match the code.

**Solution**:
1. Check Spotify Dashboard → Your App → Settings → Redirect URIs
2. Ensure `owntune://callback` is listed exactly
3. Save the settings
4. Wait a few minutes for changes to propagate

### Issue: Deep Link Doesn't Open the App

**Cause**: Platform-specific configuration missing or incorrect.

**Solution for Android**:
1. Verify `android/app/src/main/AndroidManifest.xml` has the intent-filter
2. Rebuild the app: `flutter clean && flutter run`
3. Check logcat for deep link errors: `adb logcat | grep -i "owntune"`

**Solution for iOS**:
1. Verify `ios/Runner/Info.plist` has CFBundleURLTypes
2. Rebuild the app: `flutter clean && flutter run`
3. Check Xcode console for errors

### Issue: "Invalid Client" Error

**Cause**: Client ID or Client Secret is incorrect.

**Solution**:
1. Check `lib/core/config/app_config.dart`
2. Verify credentials match your Spotify Dashboard
3. Restart the app after changing credentials

### Issue: Tokens Not Persisting

**Cause**: Hive 'auth' box not opened.

**Solution**:
1. Check `lib/main.dart` includes: `await Hive.openBox('auth');`
2. Clear app storage if corrupted:
   - Android: Settings → Apps → OwnTune → Clear Storage
   - iOS: Uninstall and reinstall

### Issue: "Insufficient Permissions" Error

**Cause**: OAuth scopes not requested.

**Solution**:
1. Check `lib/core/services/spotify_auth_service.dart`
2. Verify scopes in `login()` method include:
   - `user-read-private`
   - `playlist-read-private`
   - `user-library-read`
   - etc.
3. Log out and log back in to request new scopes

### Issue: Browser Opens but Nothing Happens

**Cause**: Deep link listener not initialized.

**Solution**:
1. Check `lib/core/app.dart` has `_initDeepLinks()` in `initState()`
2. Verify `uni_links` package is in `pubspec.yaml`
3. Run `flutter pub get`

## Testing Without Physical Device

### Android Emulator
```bash
# Test deep link manually
adb shell am start -a android.intent.action.VIEW \
  -d "owntune://callback?code=test&state=test"
```

### iOS Simulator
```bash
# Test deep link manually
xcrun simctl openurl booted "owntune://callback?code=test&state=test"
```

## Security Considerations

### 1. State Parameter
- Protects against CSRF attacks
- Generated randomly for each login
- Verified in callback handler

### 2. Token Storage
- Tokens stored locally in Hive (encrypted on device)
- Never exposed in logs or UI
- Cleared on logout

### 3. HTTPS Required
- OAuth requires HTTPS for authorization endpoint
- Custom URL schemes (owntune://) bypass this for local redirects

### 4. Client Secret Protection
- **WARNING**: Client Secret is embedded in the app
- For production, use PKCE (Proof Key for Code Exchange) instead
- Consider moving Client Credentials flow to a backend server

## Next Steps

### Recommended Improvements

1. **Implement PKCE**: Remove Client Secret from app code
2. **Add Token Encryption**: Encrypt tokens at rest using flutter_secure_storage
3. **Error Handling**: Add more specific error messages for users
4. **Offline Mode**: Cache user data for offline access
5. **Settings Screen**: Allow users to view login status and logout
6. **Analytics**: Track OAuth success/failure rates

### Additional Features

1. **Follow Artists**: Add `user-follow-read` scope
2. **Create Playlists**: Add `playlist-modify-public` scope
3. **Recently Played**: Add `user-read-recently-played` scope
4. **Playback Control**: Add `user-modify-playback-state` scope (requires Spotify Premium)

## Resources

- [Spotify OAuth Documentation](https://developer.spotify.com/documentation/web-api/concepts/authorization)
- [Flutter Deep Linking Guide](https://docs.flutter.dev/development/ui/navigation/deep-linking)
- [uni_links Package](https://pub.dev/packages/uni_links)
- [Riverpod State Management](https://riverpod.dev)

## Support

If you encounter issues not covered in this guide:

1. Check the console logs for error messages
2. Verify all configuration files match this guide
3. Try the manual deep link test commands
4. Clear app storage and try again
5. Check Spotify API Status: https://status.developer.spotify.com/

## File Checklist

Ensure these files exist and are configured correctly:

- ✅ `lib/core/services/spotify_auth_service.dart` - OAuth service
- ✅ `lib/features/auth/presentation/screens/login_screen.dart` - Login UI
- ✅ `lib/features/library/presentation/screens/library_screen.dart` - Library UI
- ✅ `lib/features/library/presentation/screens/playlist_detail_screen.dart` - Playlist UI
- ✅ `lib/core/config/app_config.dart` - Credentials (Client ID, Secret)
- ✅ `lib/core/providers/audio_providers.dart` - User data providers
- ✅ `lib/core/app.dart` - Deep link handler
- ✅ `lib/main.dart` - Deep link handler function
- ✅ `android/app/src/main/AndroidManifest.xml` - Android deep link config
- ✅ `ios/Runner/Info.plist` - iOS deep link config
- ✅ `pubspec.yaml` - uni_links dependency

---

**Ready to test!** Follow the "Testing the OAuth Flow" section above.
