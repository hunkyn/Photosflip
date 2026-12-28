# Photosflip

A personal photo and video browser for iPhone and iPad. It reads your Photos library directly. No account, no server, no extra connection.

Status: version 0.5.0. See the flow below.

## How it works

1. **Years** — a vertical wheel carousel. The selected year sits at the center of the screen: a play mark and the year label on the left, and its photo card on the right. Years above and below ride on a curved wheel: they move along an arc that bends left, tilt, shrink, and fade into black. The labels ride on a tighter inner arc. Swipe up or down to turn the wheel, or tap a year to bring it to the center. Tap the centered year to open it.
2. **Book of months** — the year opens as a closed book with a cloth cover. Tap the cover (or drag it left) to open the book. Each page is one month: month name, cover photo, and counts. Drag the page across the spine, or use the arrows, to turn pages. Swipe from the left edge of the screen (or tap **Years**) to go back. The **View N days** button on a page opens that month's days.
3. **Days** — each day is a wide photo banner with the weekday, big day number, item count, and a video mark. Tap a banner to see that day's photos and videos in a grid. Video cells show their length. Live Photos show a badge. Swipe from the left edge of the screen (or tap **Book**) to go back.
4. **Viewer** — tap a photo or video to open it full screen. Swipe between items. Videos play and loop. Pinch or double-tap a photo to zoom, then drag to pan. Swipe down (or tap the X) to close. Swipe from the left edge on the grid screen (or tap **Days**) to go back.

It uses only your local Photos library through Apple's PhotoKit. Photos in iCloud download as needed.

## Download the unsigned IPA

- Direct link (always the newest build of any branch): [Photosflip.ipa](https://github.com/hunkyn/Photosflip/releases/download/latest-ipa/Photosflip.ipa). The release is called `latest-ipa` on the Releases page.
- Versioned releases: each app version gets its own release and tag (for example `v0.5.0`). A push to `main` creates the release and tag automatically when the version in `project.yml` is new. A manual tag `vX.Y.Z` also makes a release. Download `Photosflip.ipa` from the [Releases](https://github.com/hunkyn/Photosflip/releases) page.
- Per run: open the latest green run of the "Build unsigned IPA" workflow under Actions, then download the artifact `Photosflip-unsigned-ipa` and unzip it.

The IPA is unsigned. Sign it with your own tool before you install it.

## Build

The build runs on GitHub Actions (macOS runner with Xcode) and uses XcodeGen, the same tools as the Spovinyl app.

- Project definition: [project.yml](project.yml). XcodeGen makes `Photosflip.xcodeproj` from it.
- Workflow: [.github/workflows/build-ipa.yml](.github/workflows/build-ipa.yml). Every push builds the app without code signing, wraps it into `Photosflip.ipa`, uploads it as an artifact, and updates the `latest-ipa` release.
- On `main`, the workflow also makes sure a release and tag `vX.Y.Z` exist for the version in `project.yml`. Bump `CFBundleShortVersionString` and `CFBundleVersion` for each new release. The IPA is always a release asset.
- A manual tag `vX.Y.Z` must match `CFBundleShortVersionString` in `project.yml`. It makes a versioned release.
- To build on a Mac: `brew install xcodegen && xcodegen generate`, then open `Photosflip.xcodeproj` in Xcode. Set a team to run on a device.

## Permissions

- `NSPhotoLibraryUsageDescription` explains why the app reads your photo library.
- If access is denied, the app shows an **Open Settings** button.
- With limited access, the app shows only the selected photos and says so on the year screen.

## Project layout

| Path | Purpose |
| --- | --- |
| `Photosflip/PhotosflipApp.swift` | App entry, audio session for video sound |
| `Photosflip/ContentView.swift` | Navigation and permission / empty states |
| `Photosflip/PhotoLibrary.swift` | PhotoKit access, year/month/day grouping, image and video loading |
| `Photosflip/PhotoThumb.swift` | Cached thumbnail view |
| `Photosflip/YearCarouselView.swift` | Year carousel |
| `Photosflip/MonthBookView.swift` | Book cover and page-turning month pages |
| `Photosflip/MonthDaysView.swift` | Day banners for one month |
| `Photosflip/DayPhotosView.swift` | Photo and video grid for one day |
| `Photosflip/AssetViewerView.swift` | Full-screen viewer with zoom and video playback |
| `Photosflip/Theme.swift`, `Support.swift` | Colors, palettes, haptics, formatting |
| `Photosflip/Assets.xcassets` | App icon |

## Bundle

- Bundle ID: `com.photosflip.app`
- iPhone and iPad (`TARGETED_DEVICE_FAMILY = 1,2`)
- Minimum iOS: 17.0
