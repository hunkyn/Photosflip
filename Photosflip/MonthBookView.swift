import SwiftUI

/// Months of one year shown as an open book. Swipe or drag the book to turn
/// the page. The left page shows the month cover photo; the right page shows
/// a tile for each day that has photos. Tap a day tile to open that day.
struct MonthBookView: View {
    let year: YearGroup
    let onSelectDay: (MonthGroup, DayGroup) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index: Int = 0
    @State private var drag: CGFloat = 0
    @State private var isTurning = false

    private var months: [MonthGroup] { year.months }
    private var palette: CardPalette { Theme.palette(for: year.year) }
    private var currentMonth: MonthGroup? { month(at: index) }

    private func month(at position: Int) -> MonthGroup? {
        months.indices.contains(position) ? months[position] : nil
    }

    var body: some View {
        GeometryReader { geo in
            let aspect: CGFloat = (geo.size.width >= 600 || geo.size.height < 460) ? 1.45 : 0.80
            let maxWidth = min(geo.size.width - 24, 760)
            let maxHeight = max(geo.size.height - 150, 170)
            let bookWidth = min(maxWidth, maxHeight * aspect)
            let bookHeight = bookWidth / aspect

            ZStack {
                background
                VStack(spacing: 0) {
                    header
                    Spacer(minLength: 6)
                    book(width: bookWidth, height: bookHeight)
                        .frame(width: bookWidth, height: bookHeight)
                    Spacer(minLength: 6)
                    footer
                }
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Chrome

    private var background: some View {
        ZStack {
            Color.black
            RadialGradient(
                colors: [palette.back.opacity(0.30), .clear],
                center: UnitPoint(x: 0.5, y: 0.42),
                startRadius: 30,
                endRadius: 520
            )
            RadialGradient(
                colors: [Color.black.opacity(0.5), .clear],
                center: .bottom,
                startRadius: 20,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                    Text("Years")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color.white.opacity(0.12)))
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("Back to years")

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 1) {
                Text(String(year.year))
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(months.count) \(months.count == 1 ? "month" : "months") · \(Formatters.memories(year.assets.count))")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(.top, 8)
        .frame(maxWidth: 760)
    }

    private var footer: some View {
        HStack(spacing: 16) {
            Button {
                turn(to: index - 1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(index > 0 ? Color.white : Color.white.opacity(0.25))
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color.white.opacity(0.10)))
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(index == 0)
            .accessibilityLabel("Previous month")

            VStack(spacing: 2) {
                Text(currentMonth?.name ?? "")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(index + 1) of \(months.count)")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .frame(minWidth: 110)

            Button {
                turn(to: index + 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(index < months.count - 1 ? Color.white : Color.white.opacity(0.25))
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color.white.opacity(0.10)))
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(index >= months.count - 1)
            .accessibilityLabel("Next month")
        }
        .padding(.top, 4)
        .padding(.bottom, 6)
    }

    // MARK: - Book

    private func progress(width: CGFloat) -> CGFloat {
        min(max(abs(drag) / max(width, 1), 0), 1)
    }

    private func book(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            if drag < 0, let next = month(at: index + 1) {
                spread(next, width: width, height: height)
                    .opacity(0.92)
            }
            if let current = month(at: index) {
                spread(current, width: width, height: height)
                    .rotation3DEffect(
                        .degrees(drag < 0 ? -90 * progress(width: width) : 0),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: .leading,
                        perspective: 0.45
                    )
                    .shadow(color: .black.opacity(drag < 0 ? 0.5 : 0), radius: 16, x: 8, y: 6)
            }
            if drag > 0, let previous = month(at: index - 1) {
                spread(previous, width: width, height: height)
                    .rotation3DEffect(
                        .degrees(-90 * (1 - progress(width: width))),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: .leading,
                        perspective: 0.45
                    )
                    .shadow(color: .black.opacity(0.45), radius: 18, x: 10, y: 6)
            }
        }
        .frame(width: width, height: height)
        .contentShape(Rectangle())
        .simultaneousGesture(pageDrag(width: width))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(currentMonth?.title ?? "Month") book")
    }

    private func pageDrag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { value in
                guard !isTurning else { return }
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                var proposed = value.translation.width
                if (index == 0 && proposed > 0) || (index >= months.count - 1 && proposed < 0) {
                    proposed *= 0.18
                }
                drag = proposed
            }
            .onEnded { value in
                guard !isTurning else { return }
                guard drag != 0 else { return }
                let translation = value.translation.width
                let predicted = value.predictedEndTranslation.width
                let threshold = width * 0.18
                if drag < 0, (translation < -threshold || predicted < -threshold), index < months.count - 1 {
                    finishTurn(to: index + 1, width: width)
                } else if drag > 0, (translation > threshold || predicted > threshold), index > 0 {
                    finishTurn(to: index - 1, width: width)
                } else {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        drag = 0
                    }
                }
            }
    }

    private func turn(to newIndex: Int) {
        guard months.indices.contains(newIndex), !isTurning else { return }
        finishTurn(to: newIndex, width: 400)
    }

    private func finishTurn(to newIndex: Int, width: CGFloat) {
        guard months.indices.contains(newIndex), !isTurning else { return }
        isTurning = true
        let target: CGFloat = newIndex > index ? -width : width
        let animation: Animation? = reduceMotion ? nil : .easeInOut(duration: 0.3)
        withAnimation(animation) {
            drag = target
        } completion: {
            index = newIndex
            drag = 0
            isTurning = false
            Haptics.page()
        }
    }

    private func spread(_ month: MonthGroup, width: CGFloat, height: CGFloat) -> some View {
        HStack(spacing: 0) {
            coverPage(month, width: width / 2, height: height)
            dayPage(month, width: width / 2, height: height)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(spine(width: width, height: height))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        )
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.paperShade)
                    .offset(x: 7, y: 7)
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(0.5))
                    .offset(x: 3.5, y: 3.5)
            }
        )
        .shadow(color: .black.opacity(0.55), radius: 24, x: 0, y: 16)
        .id(month.id)
    }

    private func coverPage(_ month: MonthGroup, width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            PhotoThumb(asset: month.cover?.asset, maxPixel: 1000)
            LinearGradient(
                colors: [.black.opacity(0.28), .clear, .black.opacity(0.22), .black.opacity(0.84)],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(alignment: .leading, spacing: 4) {
                Text(month.name)
                    .font(.system(size: max(width * 0.17, 20), weight: .heavy, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                Text("\(month.days.count) \(month.days.count == 1 ? "day" : "days") · \(Formatters.items(month.assets.count))")
                    .font(.system(size: max(width * 0.07, 10), weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .padding(max(width * 0.085, 12))
        }
        .frame(width: width, height: height)
        .clipped()
    }

    private func dayPage(_ month: MonthGroup, width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Theme.paper
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text("PICK A DAY")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(Theme.inkDim)
                    Spacer(minLength: 4)
                    Text("\(month.days.count) \(month.days.count == 1 ? "day" : "days")")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.inkDim)
                        .lineLimit(1)
                }
                GeometryReader { grid in
                    let spacing: CGFloat = grid.size.width >= 260 ? 10 : 7
                    let columns = grid.size.width >= 260 ? 5 : 4
                    let side = max((grid.size.width - CGFloat(columns - 1) * spacing) / CGFloat(columns), 20)
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.fixed(side), spacing: spacing), count: columns),
                            alignment: .leading,
                            spacing: spacing
                        ) {
                            ForEach(month.days) { day in
                                DayTile(day: day, side: side) {
                                    Haptics.open()
                                    onSelectDay(month, day)
                                }
                            }
                        }
                        .padding(.bottom, 4)
                    }
                }
            }
            .padding(.horizontal, max(width * 0.075, 10))
            .padding(.top, height * 0.055)
            .padding(.bottom, height * 0.04)

            // Shade near the spine.
            LinearGradient(colors: [.black.opacity(0.16), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: min(width * 0.1, 20))
                .frame(maxWidth: .infinity, alignment: .leading)
                .allowsHitTesting(false)
        }
        .frame(width: width, height: height)
        .clipped()
    }

    private func spine(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [.clear, .black.opacity(0.22), .black.opacity(0.32), .black.opacity(0.10), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 38)
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 1)
        }
        .frame(width: width, height: height)
        .allowsHitTesting(false)
    }
}

/// A square day tile with the first photo of that day and the day number.
struct DayTile: View {
    let day: DayGroup
    let side: CGFloat
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                PhotoThumb(asset: day.cover?.asset, maxPixel: 420)
                LinearGradient(
                    colors: [.clear, .black.opacity(0.12), .black.opacity(0.8)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                VStack(alignment: .leading, spacing: -2) {
                    Text(Theme.weekdayShort(day.date).uppercased())
                        .font(.system(size: max(side * 0.19, 8), weight: .heavy, design: .rounded))
                        .foregroundStyle(.white.opacity(0.82))
                    Text(String(day.dayNumber))
                        .font(.system(size: max(side * 0.38, 13), weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(side * 0.09)
                .shadow(color: .black.opacity(0.45), radius: 2, x: 0, y: 1)

                if day.hasVideo {
                    Image(systemName: "play.fill")
                        .font(.system(size: max(side * 0.2, 8), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: max(side * 0.34, 14), height: max(side * 0.34, 14))
                        .background(Circle().fill(Color.black.opacity(0.45)))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(side * 0.08)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: side * 0.2, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: side * 0.2, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.65), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 2)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("\(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide))), \(Formatters.items(day.assets.count))")
    }
}
