import Photos
import SwiftUI

struct ViewerTarget: Identifiable {
    let id = UUID()
    let day: DayGroup
    let startIndex: Int
}

/// Grid of photos and videos for one selected day.
struct DayPhotosView: View {
    let year: YearGroup
    let month: MonthGroup
    let day: DayGroup

    @Environment(\.dismiss) private var dismiss
    @State private var viewer: ViewerTarget?

    private var title: String {
        day.date.formatted(.dateTime.weekday(.wide).day().month(.wide).year())
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                topBar
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                    Text("\(month.title) · \(Formatters.items(day.assets.count))")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 14)

                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 3)], spacing: 3) {
                        ForEach(Array(day.assets.enumerated()), id: \.element.id) { offset, item in
                            Button {
                                Haptics.open()
                                viewer = ViewerTarget(day: day, startIndex: offset)
                            } label: {
                                AssetCell(asset: item.asset)
                            }
                            .buttonStyle(PressableButtonStyle())
                            .accessibilityLabel("\(item.asset.mediaType == .video ? "Video" : "Photo") \(offset + 1) of \(day.assets.count)")
                        }
                    }
                    .padding(.horizontal, 3)
                    .padding(.bottom, 24)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .edgeSwipeBack { dismiss() }
        .fullScreenCover(item: $viewer) { target in
            AssetViewerView(day: target.day, startIndex: target.startIndex)
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                    Text("Days")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color.white.opacity(0.12)))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Back to the days of \(month.title)")
            Spacer()
        }
    }
}

/// One square grid cell: thumbnail plus badges for videos, duration, and Live Photos.
struct AssetCell: View {
    let asset: PHAsset

    var body: some View {
        ZStack {
            PhotoThumb(asset: asset, maxPixel: 700)

            if asset.mediaType == .video {
                LinearGradient(
                    colors: [.clear, .black.opacity(0.55)],
                    startPoint: .center,
                    endPoint: .bottom
                )
                HStack(spacing: 4) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text(Formatters.duration(asset.duration))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.black.opacity(0.55)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(5)
            } else if asset.mediaSubtypes.contains(.photoLive) {
                Image(systemName: "livephoto")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.6), radius: 2, x: 0, y: 1)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .padding(7)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}
