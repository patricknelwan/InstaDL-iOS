# InstaDL iOS

A SwiftUI iOS app for downloading public Instagram media (posts/reels) via RapidAPI, saving to Photos, and keeping local download history.

## Features

- Paste Instagram URL (`/p/`, `/reel/`, `/reels/`, `/tv/`)
- Extract shortcode and fetch media metadata from RapidAPI
- Supports single media and carousel parsing logic
- Download media with progress
- Save media to Photos library
- Persist download history locally (Core Data)
- Browse and delete history entries

## Tech Stack

- Swift 5
- SwiftUI + MVVM
- URLSession (async/await + download delegate)
- Core Data (programmatic model)
- Photos framework

## Project Structure

```text
InstaDL-iOS/
  App/
  Core/
    Networking/
    Parsing/
    Persistence/
    Utils/
  Domain/
    Models/
    Repositories/
  Data/
    Repositories/
  Features/
    Home/
    History/
  Services/
  Resources/Config/
```

## Requirements

- Xcode 16+
- iOS 16+
- RapidAPI account + key for `instagram-scraper-stable-api.p.rapidapi.com`

## Setup

1. Clone this repo.
2. Open `InstaDL-iOS.xcodeproj`.
3. Configure RapidAPI values:
   - `InstaDL-iOS/Resources/Config/Debug.xcconfig`
   - `InstaDL-iOS/Resources/Config/Release.xcconfig`

Example:

```xcconfig
RAPIDAPI_HOST = instagram-scraper-stable-api.p.rapidapi.com
RAPIDAPI_KEY = YOUR_KEY_HERE
```

4. In Xcode, select scheme `InstaDL-iOS` and run.
5. On first save, allow Photos permission.

## Notes on API Endpoints

This app currently resolves through `get_media_data_v2.php` for reliability (the legacy reel/post endpoints may be unavailable depending on API deployment).

## Testing

- Unit tests: URL parsing, parser logic, endpoint fallback behavior
- Basic UI test: home screen input/button visibility

Run from Xcode:

- Product -> Test

## Security

- Do **not** commit real API keys to public repositories.
- Prefer environment/CI injection for Release builds.
- If a key was exposed, rotate it in RapidAPI immediately.

## Current Status

- Fetch/parsing flow works for public reels/posts
- Download + save flow fixed for temp file lifecycle issues
- Build verified successfully

## License

Add your preferred license (MIT/Apache-2.0/etc.) before publishing.
