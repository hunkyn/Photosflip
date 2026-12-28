# Photosflip

A personal photo and video browser for iPhone and iPad. It reads your Photos library directly. No account, no server, no extra connection.

Status: first version (0.1.0). See the flow below.

## How it works

1. **Years** — a vertical carousel of years. The centered year is highlighted with a tilted photo card and colored cards behind it. Swipe to browse. Tap a year to move it to the center, then tap it again (or tap **Open**) to open its months.
2. **Months as a book** — an open two-page book. The left page is the month cover photo. The right page is a grid of day tiles with the first photo of each day. Drag the book or use the arrows to turn the page.
3. **Days** — tap a day tile to see that day's photos and videos in a grid. Video cells show their length. Live Photos show a badge.
4. **Viewer** — tap a photo or video to open it full screen. Swipe between items. Videos play and loop. Pinch or double-tap a photo to zoom, then drag to pan.

It uses only your local Photos library through Apple's PhotoKit. Photos in iCloud download as needed.

## Download the unsigned IPA

- Direct link (always the newest build of any branch): [Photosflip.ipa](https://github.com/hunkyn/Photosflip/releases/download/latest-ipa/Photosflip.ipa). The release is called `latest-ipa` on the Releases page.
- Versioned releases: every version tag makes its own release (for example `v0.1.0`). Download `Photosflip.ipa` from the [Releases](https://github.com/hunkyn/Photosflip/releases) page.
- Per run: open the latest green run of the "Build unsigned IPA" workflow under Actions, then download the artifact `Photosflip-unsigned-ipa` and unzip it.

The IPA is unsigned. Sign it with your own tool before you install it.

## Build

The build runs on GitHub Actions (macOS runner with Xcode) and uses XcodeGen, the same tools as the Spovinyl app.

- Project definition: [project.yml](project.yml). XcodeGen makes `Photosflip.xcodeproj` from it.
- Workflow: [.github/workflows/build-ipa.yml](.github/workflows/build-ipa.yml). Every push builds the app without code signing, wraps it into `Photosflip.ipa`, uploads it as an artifact, and updates the `latest-ipa` release.
- A tag `vX.Y.Z` must match `CFBundleShortVersionString` in `project.yml`. It makes a versioned release.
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
| `Photosflip/MonthBookView.swift` | Month book with day tiles |
| `Photosflip/DayPhotosView.swift` | Photo and video grid for one day |
| `Photosflip/AssetViewerView.swift` | Full-screen viewer with zoom and video playback |
| `Photosflip/Theme.swift`, `Support.swift` | Colors, palettes, haptics, formatting |
| `Photosflip/Assets.xcassets` | App icon |

## Bundle

- Bundle ID: `com.photosflip.app`
- iPhone and iPad (`TARGETED_DEVICE_FAMILY = 1,2`)
- Minimum iOS: 17.0
