# InstaDL iOS Rebuild Plan (Detailed Execution Blueprint)

## 1. Goal
Build an iOS app that replicates the current Android InstaDL feature set:
- Accept Instagram URL input (`p`, `reel`, `reels`, `tv` links).
- Resolve media info through RapidAPI endpoints.
- Support single media and carousel media.
- Download media with progress.
- Save downloaded media to user Photos library.
- Persist local download history.
- Provide history browsing UI.

This plan is designed to be executable by a team (or solo) end-to-end.

---

## 2. Current Android Behavior to Match

### 2.1 API host and headers
- Base URL: `https://instagram-scraper-stable-api.p.rapidapi.com/`
- Required headers for every request:
  - `x-rapidapi-host: instagram-scraper-stable-api.p.rapidapi.com`
  - `x-rapidapi-key: <RAPIDAPI_KEY>`

### 2.2 Endpoints used
All endpoints are `GET` with query param `media_code`:
1. `/get_media_data_v2.php?media_code=<shortcode>`
2. `/get_reel_data.php?media_code=<shortcode>`
3. `/get_post_data.php?media_code=<shortcode>`

### 2.3 Request routing and fallback logic
- If URL contains `/reel/` or `/reels/`:
  - Primary: `get_reel_data`
  - Fallback: `get_media_data_v2`
- Else:
  - Primary: `get_media_data_v2`
  - Fallback: `get_post_data`

### 2.4 URL parsing behavior
Extract shortcode from:
- `instagram.com/(p|reel|reels|tv)/{shortcode}`
- `instagr.am/(p|reel|reels|tv)/{shortcode}`

### 2.5 Media extraction behavior
Response can vary in shape. Parser checks:
- `data` wrapper
- root-level `resources`
- root-level `items`
- root-level `carousel_media`
- root-level direct URL candidates (`video_url`, `download_url`, `media_url`, `display_url`, `url`, image candidates)

### 2.6 Download behavior
- Downloads from dynamic media URL returned by API response.
- Shows progress.
- Saves to device media library.
- Stores local history entry after successful save.

---

## 3. iOS Technical Stack

## 3.1 Language/framework
- Swift 5.10+
- SwiftUI (UI)
- Combine or async/await (prefer async/await for networking)

## 3.2 Persistence
Choose one:
- **Preferred:** SwiftData (iOS 17+) for faster development.
- **Alternative:** Core Data (if iOS 16 support is required).

Decision in this plan:
- Target iOS 16+, use **Core Data** for broader compatibility.

## 3.3 Networking
- `URLSession` with async/await for API requests.
- `URLSessionDownloadTask` for progress-based media downloads.

## 3.4 Dependencies
- No mandatory external dependencies required.
- Optional:
  - `Kingfisher`/`Nuke` for thumbnail loading if needed.
  - Keep dependency footprint minimal at first.

---

## 4. Project Structure (Recommended)

Use a clean, feature-oriented structure:

```text
InstaDLiOS/
  App/
    InstaDLApp.swift
    AppContainer.swift
  Core/
    Networking/
      APIConfig.swift
      APIEndpoint.swift
      APIClient.swift
      NetworkError.swift
    Parsing/
      MediaResponseParser.swift
    Persistence/
      CoreDataStack.swift
      DownloadRecordEntity+Extensions.swift
      DownloadHistoryStore.swift
    Utils/
      InstagramURLParser.swift
      Logger.swift
  Domain/
    Models/
      MediaInfo.swift
      MediaType.swift
      DownloadRecord.swift
      APIResponses.swift
    Repositories/
      InstagramRepositoryProtocol.swift
      HistoryRepositoryProtocol.swift
  Data/
    Repositories/
      InstagramRepository.swift
      HistoryRepository.swift
  Features/
    Home/
      HomeView.swift
      HomeViewModel.swift
      Components/
        URLInputCard.swift
        MediaPreviewCard.swift
        DownloadProgressView.swift
    History/
      HistoryView.swift
      HistoryViewModel.swift
      Components/
        HistoryRow.swift
  Resources/
    Config/
      Debug.xcconfig
      Release.xcconfig
```

---

## 5. Configuration and Secrets

## 5.1 Never hardcode API key
- Do not commit RapidAPI key in source.
- Configure in `xcconfig`:
  - `RAPIDAPI_HOST=instagram-scraper-stable-api.p.rapidapi.com`
  - `RAPIDAPI_KEY=$(RAPIDAPI_KEY)` or environment-injected at CI build time.

## 5.2 Runtime config loader
- `APIConfig` reads from `Bundle.main.infoDictionary` or build settings.
- Fail fast in debug if key missing.
- In release, surface user-friendly error for misconfiguration.

## 5.3 Info.plist entries
Required:
- `NSPhotoLibraryAddUsageDescription` = reason for saving media.
Optional (if reading photos):
- `NSPhotoLibraryUsageDescription`

---

## 6. Domain Models (iOS)

## 6.1 App-facing models
- `MediaType`: `.photo`, `.video`, `.reel` (or map reel to video)
- `MediaInfo`:
  - `id: String`
  - `mediaType: MediaType`
  - `downloadURL: URL`
  - `thumbnailURL: URL?`
  - `isCarousel: Bool`
  - `carouselItems: [MediaInfo]`

## 6.2 API response models
Mirror Android DTO flexibility:
- root fields optional
- nested `data` optional
- nested arrays optional
- image candidate arrays optional

Use `CodingKeys` and permissive optional decoding to avoid crashes on schema drift.

---

## 7. Networking Contract

## 7.1 Endpoint enum
`APIEndpoint`:
- `.mediaV2(mediaCode: String)`
- `.reel(mediaCode: String)`
- `.post(mediaCode: String)`

Each endpoint resolves path + query items.

## 7.2 Header injection
Every request adds:
- `x-rapidapi-host`
- `x-rapidapi-key`

## 7.3 Timeouts and retries
- Request timeout: 30s
- Resource timeout: 60s
- Retry policy:
  - No generic blind retries.
  - Apply endpoint fallback strategy only (business retry).

## 7.4 Errors
Define `NetworkError`:
- invalidURL
- requestFailed(statusCode)
- decodingFailed
- noData
- timeout
- connectivity
- unknown

---

## 8. URL Parsing + Route Selection

## 8.1 URL parser
`InstagramURLParser.extractShortcode(from:) -> String?`
Regex patterns:
- `instagram\\.com/(?:p|reel|reels|tv)/([A-Za-z0-9_-]+)`
- `instagr\\.am/(?:p|reel|reels|tv)/([A-Za-z0-9_-]+)`

## 8.2 Media type hint from URL
`isReelURL = url.contains("/reel/") || url.contains("/reels/")`

## 8.3 Fetch strategy
- If reel URL:
  - call `.reel`
  - on failure call `.mediaV2`
- Else:
  - call `.mediaV2`
  - on failure call `.post`

Only return success if parser produces a valid `MediaInfo`.

---

## 9. Response Parsing Rules (Critical)

Parser priority should match Android behavior to preserve app behavior:

1. If `response.data != nil`, parse `data`.
2. Else if `resources` exists and not empty, parse as carousel.
3. Else if `items` exists and not empty, parse as carousel.
4. Else if `carousel_media` exists and not empty, parse as carousel.
5. Else parse root-level single media URL by priority:
   - `video_url`
   - `download_url`
   - `media_url`
   - `display_url`
   - `url`
   - `image_versions.candidates.first.url`

Media type decision:
- If type contains "video" OR `media_type == 2` OR `video_url != nil` => video
- Else => photo

Carousel:
- Build child `MediaInfo` list.
- First item represents preview in parent `MediaInfo`.
- `isCarousel = items.count > 1`.

---

## 10. Download + Save Flow

## 10.1 Download service
`MediaDownloadService` responsibilities:
- Download file from `downloadURL`.
- Report progress (0.0...1.0).
- Return temp file URL.

Implement with `URLSessionDownloadDelegate` or async sequence progress wrapper.

## 10.2 Photo library save service
`MediaSaveService` responsibilities:
- Request `PHPhotoLibrary` authorization.
- Save image/video:
  - Photo: `PHAssetCreationRequest.creationRequestForAssetFromImage(atFileURL:)`
  - Video: `PHAssetCreationRequest.creationRequestForAssetFromVideo(atFileURL:)`
- Return local asset identifier.

## 10.3 History persistence on success
After successful save:
- Create history record with:
  - original Instagram URL
  - saved asset identifier or local path
  - media type
  - thumbnail URL (if available)
  - created date

## 10.4 Failure handling
- Download fail: show clear network/storage message.
- Permission denied: show “Open Settings” path.
- Parse fail: show post might be private/invalid URL.

---

## 11. UI/UX Blueprint

## 11.1 App navigation
- TabView with:
  - Home
  - History

## 11.2 Home screen states
- Idle: URL input and fetch button.
- Loading metadata: spinner.
- Metadata loaded:
  - thumbnail/media preview
  - media type badge
  - carousel count if applicable
  - download button
- Downloading:
  - progress bar + percent
- Success:
  - confirmation banner
- Error:
  - inline error card + retry action

## 11.3 History screen
- Reverse chronological list.
- Each row:
  - thumbnail
  - media type
  - source URL snippet
  - date/time
- Actions:
  - share
  - open in Photos (if asset identifier exists)
  - delete history row

## 11.4 Accessibility
- Dynamic Type support.
- VoiceOver labels for all actionable elements.
- Minimum tap target 44x44.
- Contrast AA compliance.

---

## 12. Architecture and State Management

Use MVVM + repository pattern:

- `HomeViewModel`
  - validates URL
  - triggers fetch
  - triggers download/save
  - exposes state:
    - url
    - isLoading
    - mediaInfo
    - isDownloading
    - progress
    - error
    - success

- `HistoryViewModel`
  - observes stored history
  - handles delete/share/open actions

Repositories:
- `InstagramRepositoryProtocol`
  - `func getMediaInfo(from url: String) async -> Result<MediaInfo, AppError>`
- `HistoryRepositoryProtocol`
  - CRUD for download records

---

## 13. Error Taxonomy and User Messaging

Map low-level errors to friendly messages:
- Invalid URL format
- Unable to extract media code
- Private/unavailable post
- API rate limit / quota exhausted
- Network unavailable
- Download failed
- Photo permission denied
- Save failed

Include debugging metadata in logs, not user alerts.

---

## 14. Logging and Observability

Use `os.Logger`:
- categories:
  - networking
  - parsing
  - download
  - persistence
  - ui

For each API call log:
- endpoint name
- status code
- elapsed time
- fallback used or not

Never log API key or sensitive values.

---

## 15. Testing Strategy (Detailed)

## 15.1 Unit tests
1. `InstagramURLParserTests`
   - valid and invalid patterns
   - querystring and trailing slash variants

2. `EndpointSelectionTests`
   - reel URL => reel primary, mediaV2 fallback
   - non-reel => mediaV2 primary, post fallback

3. `MediaResponseParserTests`
   - `data` wrapper case
   - `resources` carousel case
   - `items` case
   - `carousel_media` case
   - single media fallback URL fields order
   - missing fields => parse failure

4. `HistoryRepositoryTests`
   - save, fetch order, delete

## 15.2 Integration tests
- Mock `URLProtocol` for API responses.
- Validate fallback behavior when primary endpoint fails.
- Validate decode resilience with unknown fields.

## 15.3 UI tests
- Enter URL, fetch, preview visible.
- Start download and progress updates.
- Success message and history item appears.
- Permission denied flow messaging.

## 15.4 Manual QA matrix
- Post types: photo, video, reel, carousel.
- Public vs private.
- Slow network / offline.
- Large file download.
- Fresh install permissions.
- Background/foreground transitions during download.

---

## 16. Security and Compliance Checklist

1. Remove hardcoded keys from code.
2. Store keys in build config or CI secrets.
3. Ensure all traffic over HTTPS.
4. Add privacy policy describing downloaded content handling.
5. Validate Terms of Service implications for Instagram content downloads.
6. Ensure App Store metadata and legal text do not misrepresent affiliation with Instagram.

---

## 17. Release Plan and Milestones

## 17.1 Milestone 1: Foundation (Day 1-2)
- Project scaffold
- Config management
- API client and endpoint enum
- URL parser
- Base unit tests

Deliverable:
- Can call endpoints manually and decode sample payloads.

## 17.2 Milestone 2: Core fetching/parsing (Day 3-4)
- Repository + fallback logic
- Response parser
- Home ViewModel initial flow
- Parsing tests completed

Deliverable:
- Given URL, app can resolve `MediaInfo` reliably.

## 17.3 Milestone 3: Download and save (Day 5-6)
- Download service with progress
- Photo library save flow
- Permission UX
- Success/error handling

Deliverable:
- Download media and save to Photos.

## 17.4 Milestone 4: History + polish (Day 7-8)
- Core Data history persistence
- History screen
- Delete/open/share actions
- UX polish and accessibility pass

Deliverable:
- Full parity with Android MVP behavior.

## 17.5 Milestone 5: Hardening + release prep (Day 9-10)
- Integration/UI test pass
- Crash fixes
- App icons/screenshots/privacy docs
- TestFlight build

Deliverable:
- Release candidate.

---

## 18. Detailed Task Backlog

## 18.1 Setup tasks
- [ ] Create Xcode project and folder structure.
- [ ] Add xcconfig files for Debug/Release.
- [ ] Wire build settings for RapidAPI host/key.
- [ ] Add Info.plist photo permissions.

## 18.2 Networking tasks
- [ ] Implement `APIConfig`.
- [ ] Implement `APIEndpoint`.
- [ ] Implement `APIClient` with header injection.
- [ ] Implement JSON decoder strategy.
- [ ] Implement typed network errors.

## 18.3 Parsing tasks
- [ ] Create DTOs mirroring API fields.
- [ ] Implement `MediaResponseParser`.
- [ ] Implement media type and URL priority logic.
- [ ] Implement carousel mapping.

## 18.4 Repository tasks
- [ ] Implement `InstagramRepository`.
- [ ] Implement URL shortcode extraction.
- [ ] Implement fallback endpoint logic.
- [ ] Map errors to app domain errors.

## 18.5 Home UI tasks
- [ ] Build URL input UI.
- [ ] Build loading and error states.
- [ ] Build media preview card.
- [ ] Build download action and progress UI.

## 18.6 Download/save tasks
- [ ] Implement `MediaDownloadService`.
- [ ] Implement `MediaSaveService`.
- [ ] Handle permission denied UX path.
- [ ] Add robust cleanup for temp files.

## 18.7 History tasks
- [ ] Implement Core Data stack.
- [ ] Create `DownloadRecord` entity schema.
- [ ] Implement history repository.
- [ ] Build history UI and actions.

## 18.8 Quality tasks
- [ ] Unit tests for parser and URL extraction.
- [ ] Integration tests for fallback flow.
- [ ] UI tests for happy path.
- [ ] Manual QA matrix execution.

## 18.9 Release tasks
- [ ] Remove debug logs/noisy traces.
- [ ] Verify no key in source or repo history.
- [ ] Add privacy policy URL.
- [ ] Produce TestFlight build and notes.

---

## 19. Suggested Acceptance Criteria

The iOS app is considered complete when:
1. A valid Instagram URL resolves media info in under 5 seconds on normal network.
2. Reel and post URL flows both work with fallback logic.
3. Single and carousel media are both handled.
4. Download progress is visible and accurate.
5. Downloaded media appears in Photos.
6. History persists across app relaunch.
7. Invalid/private URLs produce user-friendly error.
8. No hardcoded secret exists in repository.
9. Unit tests for parser/url logic pass.
10. App runs without critical issues on latest iOS + one older supported iOS.

---

## 20. Risks and Mitigations

1. **API schema drift**
   - Mitigation: permissive optional decoding + parser fallback order + tests with fixtures.

2. **Rate limits / quota exhaustion**
   - Mitigation: explicit error mapping and retry guidance to user.

3. **App Store policy concerns**
   - Mitigation: clear legal/privacy review before release; avoid trademark confusion.

4. **Photo permission denial**
   - Mitigation: in-app prompt rationale + settings redirect flow.

5. **Large file failures**
   - Mitigation: stream/download task + resilient error handling + cleanup.

---

## 21. Implementation Sequence (Do This In Order)

1. Build project skeleton and config.
2. Implement API client and endpoint enum.
3. Implement URL parser and endpoint selection.
4. Implement DTOs and robust parser.
5. Implement repository with fallback behavior.
6. Create HomeView + HomeViewModel and fetch flow.
7. Implement download service and progress.
8. Implement save-to-Photos service and permission UX.
9. Implement Core Data history + History screen.
10. Add test coverage and QA matrix.
11. Release hardening and TestFlight packaging.

---

## 22. Optional Enhancements (After Parity)

- Batch download for carousel all-at-once.
- Better media preview player for videos.
- Localization support.
- Analytics dashboard for success/fail funnels.
- Background download reliability improvements.

---

## 23. Immediate Next Action

Start Milestone 1 by creating the iOS project scaffold and wiring secure config (`xcconfig`) so development can proceed without hardcoded keys.
