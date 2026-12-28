import AVFoundation
import Photos
import SwiftUI

struct LibraryAsset: Identifiable, Hashable {
    let asset: PHAsset
    var id: String { asset.localIdentifier }

    static func == (lhs: LibraryAsset, rhs: LibraryAsset) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

struct DayGroup: Identifiable {
    let id: String
    let date: Date
    let assets: [LibraryAsset]

    var cover: LibraryAsset? {
        assets.first(where: { $0.asset.mediaType == .image }) ?? assets.first
    }

    var dayNumber: Int {
        Calendar.current.component(.day, from: date)
    }

    var hasVideo: Bool {
        assets.contains(where: { $0.asset.mediaType == .video })
    }
}

struct MonthGroup: Identifiable {
    let id: String
    let month: Int
    let year: Int
    let date: Date
    let days: [DayGroup]
    let assets: [LibraryAsset]
    let cover: LibraryAsset?

    var name: String { Theme.monthName(month) }
    var title: String { "\(name) \(year)" }
}

struct YearGroup: Identifiable {
    let id: Int
    let year: Int
    let months: [MonthGroup]
    let assets: [LibraryAsset]
    let cover: LibraryAsset?
}

/// Reads the Photos library and groups assets by year, month, and day.
/// Also loads thumbnails, full images, and video player items with a memory cache.
@MainActor
final class PhotoLibrary: ObservableObject {
    enum Access: Equatable {
        case loading
        case allowed
        case denied
        case restricted
        case empty
        case failed(String)
    }

    @Published private(set) var access: Access = .loading
    @Published private(set) var years: [YearGroup] = []
    @Published private(set) var isLimited = false

    private let imageManager = PHCachingImageManager()
    private let cache = NSCache<NSString, UIImage>()
    private var loadTask: Task<Void, Never>?
    private var started = false

    init() {
        cache.countLimit = 600
        cache.totalCostLimit = 220 * 1024 * 1024
    }

    // MARK: - Access

    func start() async {
        guard !started else { return }
        started = true
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .notDetermined {
            let newStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            apply(newStatus)
        } else {
            apply(status)
        }
    }

    /// Called when the app comes back to the foreground. Picks up new photos
    /// and access changes made in Settings.
    func refresh() async {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .authorized || status == .limited {
            isLimited = status == .limited
            if years.isEmpty {
                // A load is already running. Do not start it again.
                if access == .loading { return }
                apply(status)
            } else {
                load(showLoading: false)
            }
        } else {
            apply(status)
        }
    }

    private func apply(_ status: PHAuthorizationStatus) {
        switch status {
        case .authorized, .limited:
            isLimited = status == .limited
            load(showLoading: true)
        case .denied:
            access = .denied
        case .restricted:
            access = .restricted
        case .notDetermined:
            access = .denied
        @unknown default:
            access = .denied
        }
    }

    private func load(showLoading: Bool) {
        if showLoading { access = .loading }
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            let built = await Task.detached(priority: .userInitiated) {
                PhotoLibrary.buildYears()
            }.value
            guard let self, !Task.isCancelled else { return }
            self.years = built
            self.access = built.isEmpty ? .empty : .allowed
        }
    }

    // MARK: - Lookup

    func year(id: Int) -> YearGroup? {
        years.first(where: { $0.id == id })
    }

    func month(yearID: Int, monthID: String) -> MonthGroup? {
        year(id: yearID)?.months.first(where: { $0.id == monthID })
    }

    func day(yearID: Int, monthID: String, dayID: String) -> DayGroup? {
        month(yearID: yearID, monthID: monthID)?.days.first(where: { $0.id == dayID })
    }

    // MARK: - Grouping

    nonisolated static func buildYears() -> [YearGroup] {
        let calendar = Calendar.current
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        options.predicate = NSPredicate(
            format: "mediaType == %d OR mediaType == %d",
            PHAssetMediaType.image.rawValue,
            PHAssetMediaType.video.rawValue
        )
        let result = PHAsset.fetchAssets(with: options)

        var buckets: [Int: [LibraryAsset]] = [:]
        result.enumerateObjects { asset, _, _ in
            guard let date = asset.creationDate else { return }
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            guard let y = parts.year, let m = parts.month, let d = parts.day else { return }
            let key = y * 10000 + m * 100 + d
            buckets[key, default: []].append(LibraryAsset(asset: asset))
        }

        // Days, oldest first.
        var dayGroups: [DayGroup] = []
        dayGroups.reserveCapacity(buckets.count)
        for key in buckets.keys.sorted() {
            let y = key / 10000
            let m = (key / 100) % 100
            let d = key % 100
            var parts = DateComponents()
            parts.year = y
            parts.month = m
            parts.day = d
            let date = calendar.date(from: parts) ?? Date()
            let assets = buckets[key] ?? []
            guard !assets.isEmpty else { continue }
            dayGroups.append(
                DayGroup(
                    id: String(format: "%04d-%02d-%02d", y, m, d),
                    date: date,
                    assets: assets
                )
            )
        }

        // Months, oldest first.
        var monthBuckets: [Int: [DayGroup]] = [:]
        for day in dayGroups {
            let parts = calendar.dateComponents([.year, .month], from: day.date)
            guard let y = parts.year, let m = parts.month else { continue }
            monthBuckets[y * 100 + m, default: []].append(day)
        }
        var monthGroups: [MonthGroup] = []
        for key in monthBuckets.keys.sorted() {
            let y = key / 100
            let m = key % 100
            let days = monthBuckets[key] ?? []
            let assets = days.flatMap { $0.assets }
            var parts = DateComponents()
            parts.year = y
            parts.month = m
            parts.day = 1
            let date = calendar.date(from: parts) ?? (days.first?.date ?? Date())
            monthGroups.append(
                MonthGroup(
                    id: String(format: "%04d-%02d", y, m),
                    month: m,
                    year: y,
                    date: date,
                    days: days,
                    assets: assets,
                    cover: pickCover(from: assets)
                )
            )
        }

        // Years, newest first.
        var yearBuckets: [Int: [MonthGroup]] = [:]
        for month in monthGroups {
            yearBuckets[month.year, default: []].append(month)
        }
        var years: [YearGroup] = []
        for y in yearBuckets.keys.sorted(by: >) {
            let months = yearBuckets[y] ?? []
            let assets = months.flatMap { $0.assets }
            years.append(
                YearGroup(
                    id: y,
                    year: y,
                    months: months,
                    assets: assets,
                    cover: pickCover(from: assets)
                )
            )
        }
        return years
    }

    /// Picks a cover photo near the middle of a time span.
    /// Prefers a large, non-screenshot, portrait-ish image.
    nonisolated static func pickCover(from assets: [LibraryAsset]) -> LibraryAsset? {
        guard !assets.isEmpty else { return nil }
        let middle = assets.count / 2
        var best: LibraryAsset?
        var bestScore = Int.min
        let reach = min(assets.count, 20)

        for offset in 0..<reach {
            for index in [middle + offset, middle - offset] where index >= 0 && index < assets.count {
                let candidate = assets[index]
                let asset = candidate.asset
                var score = 0
                if asset.mediaType == .image { score += 12 }
                if asset.mediaSubtypes.contains(.photoScreenshot) { score -= 25 }
                if asset.mediaSubtypes.contains(.photoPanorama) { score -= 12 }
                if asset.isFavorite { score += 4 }
                let longSide = CGFloat(max(asset.pixelWidth, asset.pixelHeight))
                let shortSide = CGFloat(max(min(asset.pixelWidth, asset.pixelHeight), 1))
                let ratio = longSide / shortSide
                if ratio >= 1.0 && ratio <= 1.55 {
                    score += 6
                } else if ratio <= 1.9 {
                    score += 2
                }
                if longSide >= 1600 { score += 4 }
                score -= offset
                if score > bestScore {
                    bestScore = score
                    best = candidate
                }
            }
        }
        return best ?? assets[middle]
    }

    // MARK: - Images and video

    /// Loads an image for an asset. `targetSize` is in pixels.
    func image(for asset: PHAsset, targetSize: CGSize, fill: Bool) async -> UIImage? {
        let pixelSize = CGSize(
            width: max(1, targetSize.width.rounded()),
            height: max(1, targetSize.height.rounded())
        )
        let mode: PHImageContentMode = fill ? .aspectFill : .aspectFit
        let modeKey = fill ? "fill" : "fit"
        let key = "\(asset.localIdentifier)|\(Int(pixelSize.width))x\(Int(pixelSize.height))|\(modeKey)" as NSString

        if let cached = cache.object(forKey: key) {
            return cached
        }

        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .exact
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false

        let once = OnceFlag()
        let loaded: UIImage? = await withCheckedContinuation { continuation in
            imageManager.requestImage(
                for: asset,
                targetSize: pixelSize,
                contentMode: mode,
                options: options
            ) { image, _ in
                if once.claim() {
                    continuation.resume(returning: image)
                }
            }
        }

        if let loaded {
            let cost = Int(pixelSize.width * pixelSize.height * 4)
            cache.setObject(loaded, forKey: key, cost: cost)
        }
        return loaded
    }

    func playerItem(for asset: PHAsset) async -> AVPlayerItem? {
        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .automatic
        let once = OnceFlag()
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestPlayerItem(forVideo: asset, options: options) { item, _ in
                if once.claim() {
                    continuation.resume(returning: item)
                }
            }
        }
    }
}

/// Makes sure a continuation resumes only one time,
/// even if PhotoKit calls its handler more than once.
final class OnceFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if done { return false }
        done = true
        return true
    }
}
