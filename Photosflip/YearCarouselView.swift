import SwiftUI

/// Full-screen wheel carousel of years, built to match the reference design.
/// The selected year sits at the center of the screen: its label on the left
/// and its photo card on the right. The years above and below ride on a
/// curved wheel. They move along an arc that bends left, tilt with the rim,
/// shrink, and fade into the black background. The year labels ride on a
/// tighter inner arc, so they stay close to the center. Swipe up or down to
/// turn the wheel. Tap a year to open it.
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

            GeometryReader { geo in
                wheel(size: geo.size)
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0),
                                .init(color: .black, location: 0.06),
                                .init(color: .black, location: 0.94),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
        }
        .background(Color.black.ignoresSafeArea())
        .overlay(alignment: .bottom) { bottomNote }
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Background

    private func background(for year: YearGroup?) -> some View {
        ZStack {
            Color.black
            RadialGradient(
                colors: [Color.white.opacity(0.05), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 420
            )
            if let year {
                RadialGradient(
                    colors: [Theme.palette(for: year.year).back.opacity(0.20), .clear],
                    center: UnitPoint(x: 0.64, y: 0.5),
                    startRadius: 20,
                    endRadius: 400
                )
                .animation(.easeInOut(duration: 0.35), value: year.id)
            }
        }
        .ignoresSafeArea()
    }

    private var bottomNote: some View {
        Text(isLimited
             ? "Showing selected photos only"
             : "Swipe to turn the wheel. Tap a year to open it.")
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(.white.opacity(0.38))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.bottom, 6)
            .allowsHitTesting(false)
    }

    // MARK: - Wheel layout

    private struct WheelMetrics {
        let size: CGSize
        let cardWidth: CGFloat
        let cardHeight: CGFloat
        let cardPitch: CGFloat
        let cardCenterX: CGFloat
        let cardBend: CGFloat
        let labelPitch: CGFloat
        let labelCenterX: CGFloat
        let labelBend: CGFloat
        let labelFont: CGFloat

        init(size: CGSize) {
            self.size = size
            let w = size.width
            let h = size.height
            let cw = min(min(w * 0.36, h * 0.17), 230)
            cardWidth = cw
            cardHeight = cw / 0.66
            cardPitch = min(cardHeight * 1.06, h * 0.27)
            cardCenterX = w * 0.645
            cardBend = w * 0.080
            labelPitch = cardPitch * 0.58
            labelCenterX = w * 0.285
            labelBend = w * 0.040
            labelFont = min(w * 0.105, 64)
        }
    }

    private func wheel(size: CGSize) -> some View {
        let m = WheelMetrics(size: size)
        let visualIndex = CGFloat(safeIndex) - dragOffset / max(m.cardPitch, 1)

        return ZStack {
            ForEach(visiblePositions, id: \.self) { position in
                if let item = year(at: position) {
                    let r = CGFloat(position) - visualIndex
                    card(item, position: position, r: r, metrics: m)
                        .zIndex(Double(20 - abs(r)))
                    label(item, position: position, r: r, metrics: m)
                        .zIndex(Double(30 - abs(r)))
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .contentShape(Rectangle())
        .simultaneousGesture(wheelDrag(pitch: m.cardPitch))
    }

    private var visiblePositions: [Int] {
        let lower = max(0, safeIndex - 3)
        let upper = min(years.count - 1, safeIndex + 3)
        guard lower <= upper else { return [] }
        return Array(lower...upper)
    }

    // MARK: - Card

    private func card(_ year: YearGroup, position: Int, r: CGFloat, metrics m: WheelMetrics) -> some View {
        let d = min(abs(r), 3)
        let arc = radians(min(max(r * 34, -88), 88))
        let base = radians(34)
        let y = m.size.height / 2 + m.cardPitch * CGFloat(sin(Double(arc)) / sin(Double(base)))
        let x = m.cardCenterX - m.cardBend * min(r * r, 5)
        let scale = max(0.62, 1 - 0.13 * d)
        let turn = max(-36, min(36, r * 15))
        let tilt = max(-26, min(26, -r * 9))
        let opacity: CGFloat = max(0, min(1, 1 - max(0, d - 0.6) * 0.40))
        let blur = min(max(d - 0.7, 0) * 2.2, 4)
        let focus = max(0, 1 - d)

        return YearCard(year: year, focus: focus)
            .frame(width: m.cardWidth, height: m.cardHeight)
            .contentShape(Rectangle())
            .scaleEffect(scale)
            .rotation3DEffect(.degrees(Double(tilt)), axis: (x: 1, y: 0, z: 0), perspective: 0.22)
            .rotationEffect(.degrees(Double(turn)))
            .opacity(Double(opacity))
            .blur(radius: blur)
            .onTapGesture { handleTap(position) }
            .position(x: x, y: y)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Year \(year.year), \(year.assets.count) photos and videos")
            .accessibilityHint(position == safeIndex ? "Opens the months of this year" : "Moves this year to the center")
            .accessibilityAddTraits(.isButton)
    }

    // MARK: - Label

    private func label(_ year: YearGroup, position: Int, r: CGFloat, metrics m: WheelMetrics) -> some View {
        let d = min(abs(r), 3)
        let y = m.size.height / 2 + m.labelPitch * r
        let x = m.labelCenterX - m.labelBend * min(r * r, 6)
        let angle = max(-30, min(30, r * 13))
        let scale = max(0.70, 1 - 0.12 * d)
        let focused = d < 0.5
        let opacity: CGFloat = focused ? 1 : max(0.30, 0.66 - 0.14 * (d - 1))
        let blur = min(max(d - 1.15, 0) * 2.6, 4)

        return HStack(spacing: m.labelFont * 0.24) {
            if focused {
                Image(systemName: "play.fill")
                    .font(.system(size: m.labelFont * 0.68, weight: .heavy))
                    .foregroundStyle(.white)
            }
            Text(String(year.year))
                .font(.system(size: m.labelFont, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .fixedSize()
        }
        .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
        .contentShape(Rectangle())
        .scaleEffect(scale)
        .rotationEffect(.degrees(Double(angle)))
        .opacity(Double(opacity))
        .blur(radius: blur)
        .onTapGesture { handleTap(position) }
        .position(x: x, y: y)
        .accessibilityHidden(true)
    }

    // MARK: - Gestures

    private func radians(_ degrees: CGFloat) -> CGFloat {
        degrees * .pi / 180
    }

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

/// One photo card on the wheel: a photo card with a white card and a colored
/// card stacked behind it. The year sits at the top of the photo.
struct YearCard: View {
    let year: YearGroup
    /// 1 when the card is centered, 0 for a neighbor.
    let focus: CGFloat

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let palette = Theme.palette(for: year.year)
            let corner = width * 0.115
            let focused = focus > 0.5

            ZStack {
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
                        colors: [.black.opacity(0.40), .clear, .black.opacity(0.05), .black.opacity(0.62)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    VStack {
                        Text(String(year.year))
                            .font(.system(size: height * 0.19, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white.opacity(0.94))
                            .shadow(color: .black.opacity(0.4), radius: 10, x: 0, y: 4)
                            .padding(.top, height * 0.045)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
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
                    color: palette.back.opacity(focused ? 0.45 : 0.18),
                    radius: focused ? 22 : 10,
                    x: 0,
                    y: 10
                )
            }
            .frame(width: width + 16, height: height + 14)
        }
    }
}
