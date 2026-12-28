import SwiftUI

/// The days of one month. Each day is a wide photo banner with the day
/// number, weekday, and item count. Tap a banner to see that day's photos.
struct MonthDaysView: View {
    let year: YearGroup
    let month: MonthGroup
    let onSelectDay: (DayGroup) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        GeometryReader { geo in
            let palette = Theme.palette(for: year.year)
            let columns: [GridItem] = geo.size.width >= 700
                ? [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                : [GridItem(.flexible())]

            ZStack {
                background(palette: palette)

                VStack(alignment: .leading, spacing: 0) {
                    topBar
                        .padding(.horizontal, 16)
                        .padding(.top, 6)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(month.name)
                            .font(.system(size: 46, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text("\(month.days.count) \(month.days.count == 1 ? "day" : "days") · \(Formatters.memories(month.assets.count))")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 18)

                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(month.days) { day in
                                Button {
                                    Haptics.open()
                                    onSelectDay(day)
                                } label: {
                                    DayBanner(day: day)
                                }
                                .buttonStyle(PressableButtonStyle())
                                .accessibilityLabel("\(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide))), \(Formatters.items(day.assets.count))")
                                .accessibilityHint("Opens the photos of this day")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 28)
                    }
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .edgeSwipeBack { dismiss() }
    }

    private func background(palette: CardPalette) -> some View {
        ZStack {
            Color.black
            PhotoThumb(asset: month.cover?.asset, maxPixel: 300)
                .blur(radius: 55)
                .opacity(0.42)
                .ignoresSafeArea()
            LinearGradient(
                colors: [Color.black.opacity(0.35), Color.black.opacity(0.78), Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            RadialGradient(
                colors: [palette.back.opacity(0.22), .clear],
                center: .top,
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()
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
                    Text("Book")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color.white.opacity(0.14)))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Back to the month book")
            Spacer()
            Text(String(year.year))
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
        }
    }
}

/// Wide photo banner for one day.
struct DayBanner: View {
    let day: DayGroup

    var body: some View {
        ZStack(alignment: .leading) {
            PhotoThumb(asset: day.cover?.asset, maxPixel: 900)
            LinearGradient(
                colors: [.black.opacity(0.74), .black.opacity(0.28), .black.opacity(0.55)],
                startPoint: .leading,
                endPoint: .trailing
            )

            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: -5) {
                    Text(Theme.weekdayShort(day.date).uppercased())
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(.white.opacity(0.74))
                    Text(String(day.dayNumber))
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                .frame(minWidth: 58, alignment: .leading)

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 8) {
                    Text(Formatters.items(day.assets.count))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.2)))
                    HStack(spacing: 5) {
                        if day.hasVideo {
                            Image(systemName: "video.fill")
                                .font(.system(size: 10, weight: .bold))
                        }
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .heavy))
                    }
                    .foregroundStyle(.white.opacity(0.82))
                }
            }
            .padding(.horizontal, 18)
        }
        .frame(height: 104)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.4), radius: 10, x: 0, y: 6)
    }
}
