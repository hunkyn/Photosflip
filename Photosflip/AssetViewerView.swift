import AVKit
import Photos
import SwiftUI

/// Full-screen viewer for one day. Swipe between photos and videos.
/// Pinch or double-tap a photo to zoom. Videos play and loop while shown.
struct AssetViewerView: View {
    let day: DayGroup

    @Environment(\.dismiss) private var dismiss
    @State private var index: Int
    @State private var dragDown: CGFloat = 0
    @State private var isZoomed = false

    init(day: DayGroup, startIndex: Int) {
        self.day = day
        let last = max(day.assets.count - 1, 0)
        _index = State(initialValue: min(max(startIndex, 0), last))
    }

    private var title: String {
        day.date.formatted(.dateTime.weekday(.wide).day().month(.wide).year())
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ZStack {
                TabView(selection: $index) {
                    ForEach(Array(day.assets.enumerated()), id: \.element.id) { offset, item in
                        AssetPage(asset: item.asset, isActive: offset == index) { zoomed in
                            if offset == index {
                                isZoomed = zoomed
                            }
                        }
                        .tag(offset)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea()
            }
            .overlay(alignment: .top) { topBar }
            .offset(y: dragDown)
            .scaleEffect(1 - min(dragDown / 1600, 0.10))
        }
        .background(
            SwipeDownDismiss(
                onChanged: { distance in
                    guard !isZoomed else { return }
                    dragDown = distance
                },
                onEnded: { distance, projected in
                    guard !isZoomed else { return }
                    if distance > 110 || projected > 320 {
                        Haptics.page()
                        dismiss()
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            dragDown = 0
                        }
                    }
                }
            )
        )
        .onChange(of: index) { _, _ in
            isZoomed = false
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.16)))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Close viewer")

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(index + 1) of \(day.assets.count)")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 26)
        .background(
            LinearGradient(colors: [.black.opacity(0.72), .clear], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
        )
    }
}

/// Picks the photo or video page for one asset.
struct AssetPage: View {
    let asset: PHAsset
    let isActive: Bool
    let onZoomChanged: (Bool) -> Void

    var body: some View {
        Group {
            if asset.mediaType == .video {
                VideoPage(asset: asset, isActive: isActive)
            } else {
                ImagePage(asset: asset, isActive: isActive, onZoomChanged: onZoomChanged)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Full-screen photo with pinch zoom, double-tap zoom, and pan while zoomed.
struct ImagePage: View {
    let asset: PHAsset
    let isActive: Bool
    let onZoomChanged: (Bool) -> Void

    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?
    @State private var failed = false
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                if let image {
                    zoomable(image: image, size: geo.size)
                } else if failed {
                    VStack(spacing: 10) {
                        Image(systemName: "photo")
                            .font(.system(size: 40, weight: .semibold))
                        Text("This photo cannot be loaded.")
                            .font(.subheadline)
                    }
                    .foregroundStyle(.white.opacity(0.6))
                } else {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .task(id: "\(asset.localIdentifier)-\(Int(geo.size.width))x\(Int(geo.size.height))") {
                image = nil
                failed = false
                let pixels = pixelTarget(for: geo.size)
                let loaded = await library.image(for: asset, targetSize: pixels, fill: false)
                guard !Task.isCancelled else { return }
                if let loaded {
                    image = loaded
                } else {
                    failed = true
                }
            }
            .onChange(of: isActive) { _, active in
                if !active { resetZoom() }
            }
            .onChange(of: scale > 1.01) { _, zoomed in
                onZoomChanged(zoomed)
            }
            .onDisappear {
                onZoomChanged(false)
            }
        }
    }

    private func pixelTarget(for size: CGSize) -> CGSize {
        let boost: CGFloat = 1.7
        var width = max(size.width * displayScale * boost, 1)
        var height = max(size.height * displayScale * boost, 1)
        let cap: CGFloat = 3200
        let longest = max(width, height)
        if longest > cap {
            let factor = cap / longest
            width *= factor
            height *= factor
        }
        return CGSize(width: width.rounded(), height: height.rounded())
    }

    @ViewBuilder
    private func zoomable(image: UIImage, size: CGSize) -> some View {
        let base = Image(uiImage: image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size.width, height: size.height)
            .scaleEffect(scale)
            .offset(offset)
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    if scale > 1.05 {
                        scale = 1
                        offset = .zero
                    } else {
                        scale = 2.5
                    }
                    lastScale = scale
                    lastOffset = offset
                }
            }

        if scale > 1.01 {
            base
                .highPriorityGesture(
                    DragGesture()
                        .onChanged { value in
                            let proposed = CGSize(
                                width: lastOffset.width + value.translation.width,
                                height: lastOffset.height + value.translation.height
                            )
                            offset = clamp(proposed, in: size, scale: scale)
                        }
                        .onEnded { _ in
                            lastOffset = offset
                        }
                )
                .simultaneousGesture(magnify(in: size))
        } else {
            base
                .simultaneousGesture(magnify(in: size))
        }
    }

    private func magnify(in size: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                scale = min(max(lastScale * value.magnification, 1), 6)
            }
            .onEnded { _ in
                if scale <= 1.01 {
                    resetZoom()
                } else {
                    offset = clamp(offset, in: size, scale: scale)
                    lastScale = scale
                    lastOffset = offset
                }
            }
    }

    private func clamp(_ proposed: CGSize, in size: CGSize, scale: CGFloat) -> CGSize {
        let maxX = max(size.width * (scale - 1) / 2, 0)
        let maxY = max(size.height * (scale - 1) / 2, 0)
        return CGSize(
            width: min(max(proposed.width, -maxX), maxX),
            height: min(max(proposed.height, -maxY), maxY)
        )
    }

    private func resetZoom() {
        scale = 1
        lastScale = 1
        offset = .zero
        lastOffset = .zero
    }
}

/// Full-screen video that plays and loops while its page is shown.
struct VideoPage: View {
    let asset: PHAsset
    let isActive: Bool

    @EnvironmentObject private var library: PhotoLibrary
    @State private var player: AVPlayer?
    @State private var failed = false

    var body: some View {
        ZStack {
            Color.black
            if let player {
                VideoPlayer(player: player)
            } else if failed {
                VStack(spacing: 10) {
                    Image(systemName: "video.slash")
                        .font(.system(size: 40, weight: .semibold))
                    Text("This video cannot be played.")
                        .font(.subheadline)
                }
                .foregroundStyle(.white.opacity(0.6))
            } else {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: asset.localIdentifier) {
            failed = false
            let item = await library.playerItem(for: asset)
            guard !Task.isCancelled else { return }
            if let item {
                let newPlayer = AVPlayer(playerItem: item)
                newPlayer.actionAtItemEnd = .none
                player = newPlayer
                if isActive { newPlayer.play() }
            } else {
                failed = true
            }
        }
        .onChange(of: isActive) { _, active in
            if active {
                player?.play()
            } else {
                player?.pause()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { note in
            guard let item = note.object as? AVPlayerItem, item === player?.currentItem else { return }
            player?.seek(to: .zero)
            player?.play()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}
