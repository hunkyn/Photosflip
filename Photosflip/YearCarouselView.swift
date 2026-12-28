import SwiftUI

/// Full-screen vertical carousel of years. The selected year always sits in
/// the middle of the visible area between the header and the footer. Swipe up
/// or down to move through the years. Tap the centered year to open it.
struct YearCarouselView: View {
    let years: [YearGroup]
    let isLimited: Bool
    let onOpenYear: (YearGroup) -> Void

    @State private var index = 0
    @State private var dragOffset: CGFloat = 0
    @State private var nearestIndex = 0

    private var safeIndex: Int {
        min(max(index, 0), max(years.count - 1, 0))
    }

    private var safeNearest: Int {
        min(max(nearestIndex, 0), max(years.count - 1, 0))
    }

    private func year(at position: Int) -> YearGroup? {
        years.indices.contains(position) ? years[position] : nil
    }

    private func clampedIndex(_ visual: CGFloat) -> Int {
        let rounded = Int(visual.rounded())
        return min(max(rounded, 0), max(years.count - 1, 0))
    }

    var body: some View {
        ZStack {
            background(for: year(at: safeNearest))

            VStack(spacing: 0) {
                header

                GeometryReader { geo in
                    carousel(size: geo.size)
                }
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.07),
                            .init(color: .black, location: 0.93),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                footer(nearest: safeNearest)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Background

    private func background(for year: YearGroup?) -> some View {
        ZStack {
            Color.black
            RadialGradient(
                colors: [Color.white.opacity(0.07), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 420
            )
            if let year {
                RadialGradient(
                    colors: [Theme.palette(for: year.year).back.opacity(0.26), .clear],
                    center: UnitPoint(x: 0.74, y: 0.5),
                    startRadius: 20,
                    endRadius: 430
                )
                .animation(.easeInOut(duration: 0.35), value: year.id)
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Header and footer

    private var header: some View {
        VStack(spacing: 2) {
            Text("PHOTOSFLIP")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .tracking(3.5)
                .foregroundStyle(.white.opacity(0.55))
            Text("Pick a year")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(.top, 6)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
    }

    private func footer(nearest: Int) -> some View {
        VStack(spacing: 8) {
            if let selected = year(at: nearest) {
                Button {
                    Haptics.open()
                    onOpenYear(selected)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12, weight: .heavy))
                        Text("Open \(String(selected.year))")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(.white))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel("Open \(selected.year)")
            }
            Text(isLimited
                 ? "Showing selected photos only"
                 : "Swipe up or down to browse. Tap the year to open it.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.45))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Carousel

    private func carousel(size: CGSize) -> some View {
        let rowHeight = min(max(size.height * 0.54, 170), 300)
        let pitch = max(rowHeight * 0.95, 1)
        let contentWidth = min(size.width, 700)
        let visualIndex = CGFloat(safeIndex) - dragOffset / pitch

        return ZStack {
            ForEach(visiblePositions, id: \.self) { position in
                if let item = year(at: position) {
                    row(
                        item,
                        position: position,
                        visualIndex: visualIndex,
                        rowHeight: rowHeight,
                        contentWidth: contentWidth
                    )
                    .position(
                        x: size.width / 2,
                        y: size.height / 2 + (CGFloat(position) - visualIndex) * pitch
                    )
                    .zIndex(Double(20 - abs(CGFloat(position) - visualIndex)))
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .simultaneousGesture(wheelDrag(pitch: pitch))
    }

    private var visiblePositions: [Int] {
        let lower = max(0, safeIndex - 3)
        let upper = min(years.count - 1, safeIndex + 3)
        guard lower <= upper else { return [] }
        return Array(lower...upper)
    }

    // MARK: - Rows

    private func row(
        _ year: YearGroup,
        position: Int,
        visualIndex: CGFloat,
        rowHeight: CGFloat,
        contentWidth: CGFloat
    ) -> some View {
        let relative = CGFloat(position) - visualIndex
        let distance = abs(relative)
        let focus = max(0, 1 - distance)
        let opacity = max(0, 1 - max(0, distance - 0.25) * 0.55)
        let blur = min(max(distance - 0.25, 0) * 1.7, 2.6)
        let scale = 0.80 + 0.20 * focus

        return Button {
            handleTap(position)
        } label: {
            YearRow(year: year, focus: focus)
                .frame(width: contentWidth, height: rowHeight)
        }
        .buttonStyle(.plain)
        .scaleEffect(scale)
        .opacity(opacity)
        .blur(radius: blur)
        .accessibilityLabel("Year \(year.year), \(year.assets.count) photos and videos")
        .accessibilityHint(position == safeIndex ? "Opens the months of this year" : "Moves this year to the center")
    }

    // MARK: - Gestures

    private func wheelDrag(pitch: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard years.count > 1 else { return }
                var proposed = min(max(value.translation.height, -pitch * 2), pitch * 2)
                let visual = CGFloat(safeIndex) - proposed / pitch
                if visual < 0 {
                    proposed = max(proposed, 0) * 0.30
                } else if visual > CGFloat(years.count - 1) {
                    proposed = min(proposed, 0) * 0.30
                }
                dragOffset = proposed

                let nearest = clampedIndex(CGFloat(safeIndex) - proposed / pitch)
                if nearest != nearestIndex {
                    nearestIndex = nearest
                    Haptics.select()
                }
            }
            .onEnded { value in
                guard years.count > 1 else {
                    dragOffset = 0
                    nearestIndex = safeIndex
                    return
                }
                let projected = min(max(value.predictedEndTranslation.height, -pitch * 4), pitch * 4)
                let projectedVisual = CGFloat(safeIndex) - projected / pitch
                let lower = max(0, safeIndex - 2)
                let upper = min(years.count - 1, safeIndex + 2)
                var target = Int(projectedVisual.rounded())
                target = min(max(target, lower), upper)
                if abs(dragOffset) < pitch * 0.08 && target != safeIndex {
                    target = safeIndex
                }
                if target != safeIndex {
                    Haptics.select()
                }
                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                    index = target
                    dragOffset = 0
                    nearestIndex = target
                }
            }
    }

    private func handleTap(_ position: Int) {
        guard years.indices.contains(position) else { return }
        if position == safeIndex && abs(dragOffset) < 1 {
            Haptics.open()
            onOpenYear(years[position])
        } else {
            Haptics.select()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                index = position
                dragOffset = 0
                nearestIndex = position
            }
        }
    }
}

/// One carousel item: the year label on the left and a tilted photo card
/// with colored cards stacked behind it on the right.
struct YearRow: View {
    let year: YearGroup
    /// 1 when the row is centered, 0 for a neighbor.
    let focus: CGFloat

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let palette = Theme.palette(for: year.year)
            let cardHeight = height * 0.80
            let cardWidth = min(cardHeight * 0.78, width * 0.46)
            let cardSlot = cardWidth + 16
            let spacing: CGFloat = 10
            let horizontal: CGFloat = 20
            let labelWidth = max(width - cardSlot - spacing - horizontal * 2, 70)
            let yearFont = min(max(height * 0.145, 28), 42)
            let focused = focus > 0.5

            HStack(alignment: .center, spacing: spacing) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 7) {
                        if focused {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: yearFont * 0.58, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Text(String(year.year))
                            .font(.system(size: yearFont, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }
                    Text("\(year.months.count) \(year.months.count == 1 ? "month" : "months") · \(Formatters.memories(year.assets.count))")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.58))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .opacity(Double(focus))
                }
                .frame(width: labelWidth, alignment: .leading)
                .layoutPriority(1)

                Spacer(minLength: 0)

                card(palette: palette, width: cardWidth, height: cardHeight, focused: focused)
                    .frame(width: cardSlot, height: height)
            }
            .padding(.horizontal, horizontal)
            .frame(width: width, height: height)
        }
    }

    private func card(palette: CardPalette, width: CGFloat, height: CGFloat, focused: Bool) -> some View {
        let corner = width * 0.115
        return ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(palette.back)
                .frame(width: width * 0.95, height: height * 0.95)
                .rotationEffect(.degrees(8))
                .offset(x: 12, y: 5)
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color(red: 0.98, green: 0.96, blue: 0.92))
                .frame(width: width * 0.96, height: height * 0.96)
                .rotationEffect(.degrees(4))
                .offset(x: 6, y: 2)

            ZStack {
                PhotoThumb(asset: year.cover?.asset, maxPixel: 1100)
                LinearGradient(
                    colors: [.black.opacity(0.38), .clear, .black.opacity(0.05), .black.opacity(0.62)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                VStack {
                    Text(String(year.year))
                        .font(.system(size: height * 0.19, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white.opacity(0.94))
                        .shadow(color: .black.opacity(0.4), radius: 10, x: 0, y: 4)
                        .padding(.top, height * 0.045)
                    Spacer()
                    HStack {
                        Text(Formatters.memories(year.assets.count))
                            .font(.system(size: max(height * 0.052, 10), weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, width * 0.085)
                    .padding(.bottom, height * 0.065)
                }
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
            )
            .shadow(
                color: palette.back.opacity(focused ? 0.45 : 0.15),
                radius: focused ? 22 : 8,
                x: 0,
                y: 10
            )
            .rotationEffect(.degrees(focused ? -4.5 : 2.5))
        }
        .frame(width: width + 16, height: height + 14)
    }
}
