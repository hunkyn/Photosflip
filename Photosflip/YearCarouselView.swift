import SwiftUI

/// Vertical carousel of years. The centered year is highlighted.
/// Tap a year to bring it to the center. Tap it again to open its months.
struct YearCarouselView: View {
    let years: [YearGroup]
    let isLimited: Bool
    let onOpenYear: (YearGroup) -> Void

    @State private var selectedID: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(years: [YearGroup], isLimited: Bool, onOpenYear: @escaping (YearGroup) -> Void) {
        self.years = years
        self.isLimited = isLimited
        self.onOpenYear = onOpenYear
        _selectedID = State(initialValue: years.first?.id)
    }

    private var selectedYear: YearGroup? {
        years.first(where: { $0.id == selectedID }) ?? years.first
    }

    var body: some View {
        GeometryReader { geo in
            let rowHeight = min(max(geo.size.height * 0.36, 240), 380)
            let margin = max((geo.size.height - rowHeight) / 2, 0)
            let contentWidth = min(geo.size.width, 700)

            ZStack {
                background

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            ForEach(years) { year in
                                Button {
                                    handleTap(year, proxy: proxy)
                                } label: {
                                    YearRow(year: year, isSelected: selectedID == year.id)
                                        .frame(height: rowHeight)
                                        .frame(maxWidth: contentWidth)
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                                .id(year.id)
                                .accessibilityLabel("Year \(year.year), \(year.assets.count) photos and videos")
                                .accessibilityHint(selectedID == year.id ? "Opens the months of this year" : "Moves this year to the center")
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                    .scrollPosition(id: $selectedID, anchor: .center)
                    .contentMargins(.vertical, margin, for: .scrollContent)
                }
                .overlay(alignment: .top) { header }
                .overlay(alignment: .bottom) { footer }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var background: some View {
        ZStack {
            Color.black
            RadialGradient(
                colors: [Color.white.opacity(0.08), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 420
            )
            if let selected = selectedYear {
                RadialGradient(
                    colors: [Theme.palette(for: selected.year).back.opacity(0.24), .clear],
                    center: UnitPoint(x: 0.72, y: 0.5),
                    startRadius: 20,
                    endRadius: 420
                )
                .animation(.easeInOut(duration: 0.45), value: selected.id)
            }
        }
        .ignoresSafeArea()
    }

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
        .padding(.top, 10)
        .padding(.bottom, 28)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [.black.opacity(0.94), .black.opacity(0.72), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        )
        .allowsHitTesting(false)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            if let selected = selectedYear {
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
                 : "Swipe to browse. Tap a year twice to open it.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.45))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 30)
        .padding(.bottom, 8)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [.clear, .black.opacity(0.78), .black.opacity(0.96)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    private func handleTap(_ year: YearGroup, proxy: ScrollViewProxy) {
        if selectedID == year.id {
            Haptics.open()
            onOpenYear(year)
            return
        }
        Haptics.select()
        if reduceMotion {
            selectedID = year.id
            proxy.scrollTo(year.id, anchor: .center)
        } else {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                selectedID = year.id
                proxy.scrollTo(year.id, anchor: .center)
            }
        }
    }
}

/// One row of the year carousel: a big year label and a tilted photo card
/// with colored cards stacked behind it.
struct YearRow: View {
    let year: YearGroup
    let isSelected: Bool

    var body: some View {
        GeometryReader { geo in
            let palette = Theme.palette(for: year.year)
            let cardHeight = geo.size.height * 0.82
            let cardWidth = min(cardHeight * 0.84, geo.size.width * 0.56)
            let cardSlot = cardWidth + 26
            let spacing: CGFloat = 10
            let horizontal: CGFloat = 16
            let labelWidth = max(geo.size.width - cardSlot - spacing - horizontal * 2, 56)

            HStack(spacing: spacing) {
                label
                    .frame(width: labelWidth, alignment: .trailing)
                card(palette: palette, width: cardWidth, height: cardHeight)
                    .frame(width: cardSlot, height: geo.size.height)
            }
            .padding(.horizontal, horizontal)
            .frame(width: geo.size.width, height: geo.size.height)
            .scaleEffect(isSelected ? 1 : 0.88)
            .opacity(isSelected ? 1 : 0.58)
            .blur(radius: isSelected ? 0 : 1.2)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: isSelected)
        }
    }

    private var label: some View {
        HStack(spacing: 7) {
            if isSelected {
                Image(systemName: "play.fill")
                    .font(.system(size: 19, weight: .heavy))
                    .foregroundStyle(.white)
                    .transition(.scale.combined(with: .opacity))
            }
            Text(String(year.year))
                .font(.system(size: isSelected ? 31 : 26, weight: .heavy, design: .rounded))
                .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.55))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    private func card(palette: CardPalette, width: CGFloat, height: CGFloat) -> some View {
        let corner = min(width, height) * 0.11
        return ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(palette.back)
                .frame(width: width * 0.96, height: height * 0.96)
                .rotationEffect(.degrees(8))
                .offset(x: 13, y: 5)
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color.white)
                .frame(width: width * 0.97, height: height * 0.97)
                .rotationEffect(.degrees(4))
                .offset(x: 7, y: 2)

            ZStack {
                PhotoThumb(asset: year.cover?.asset, maxPixel: 1100)
                LinearGradient(
                    colors: [.black.opacity(0.42), .clear, .black.opacity(0.1), .black.opacity(0.62)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                VStack {
                    Text(String(year.year))
                        .font(.system(size: height * 0.2, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        .shadow(color: .black.opacity(0.45), radius: 10, x: 0, y: 4)
                        .padding(.top, height * 0.04)
                    Spacer()
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(year.assets.count)")
                                .font(.system(size: height * 0.095, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                            Text(year.assets.count == 1 ? "memory" : "memories")
                                .font(.system(size: height * 0.05, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.78))
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, width * 0.08)
                    .padding(.bottom, height * 0.07)
                }
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            )
            .shadow(
                color: palette.back.opacity(isSelected ? 0.42 : 0.15),
                radius: isSelected ? 20 : 8,
                x: 0,
                y: 10
            )
            .rotationEffect(.degrees(isSelected ? -5 : 2.5))
        }
        .frame(width: width + 26, height: height + 14)
    }
}
