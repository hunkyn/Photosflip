import SwiftUI

/// The months of one year shown as a real book. It starts closed with a
/// cloth cover. Tap the cover to open it. Each page is one month. Drag the
/// page across the spine, or use the arrows, to turn pages. The button on a
/// page opens that month's list of days.
struct MonthBookView: View {
    let year: YearGroup
    let onOpenDays: (MonthGroup) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOpen = false
    @State private var isOpening = false
    @State private var coverAngle: CGFloat = 0
    @State private var index = 0
    @State private var drag: CGFloat = 0
    @State private var isTurning = false

    private var months: [MonthGroup] { year.months }
    private var palette: CardPalette { Theme.palette(for: year.year) }
    private var safeIndex: Int { min(max(index, 0), max(months.count - 1, 0)) }
    private var currentMonth: MonthGroup? { month(at: safeIndex) }

    private var pageShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 8,
            bottomLeadingRadius: 8,
            bottomTrailingRadius: 22,
            topTrailingRadius: 22,
            style: .continuous
        )
    }

    private func month(at position: Int) -> MonthGroup? {
        months.indices.contains(position) ? months[position] : nil
    }

    private func progress(width: CGFloat) -> CGFloat {
        min(max(abs(drag) / max(width, 1), 0), 1)
    }

    var body: some View {
        GeometryReader { geo in
            let aspect: CGFloat = 0.74
            let maxWidth = min(geo.size.width - 40, 560)
            let maxHeight = max(geo.size.height - 140, 190)
            let bookWidth = min(maxWidth, maxHeight * aspect)
            let bookHeight = bookWidth / aspect

            ZStack {
                background
                VStack(spacing: 0) {
                    header
                    Spacer(minLength: 8)
                    book(width: bookWidth, height: bookHeight)
                        .frame(width: bookWidth, height: bookHeight)
                    Spacer(minLength: 8)
                    footer(width: bookWidth)
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .edgeSwipeBack { dismiss() }
    }

    // MARK: - Background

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

    // MARK: - Chrome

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
        .padding(.top, 6)
        .frame(maxWidth: .infinity)
        .frame(height: 48)
    }

    @ViewBuilder
    private func footer(width: CGFloat) -> some View {
        if isOpen {
            HStack(spacing: 16) {
                Button {
                    turn(to: safeIndex - 1, width: width)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(safeIndex > 0 ? Color.white : Color.white.opacity(0.25))
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(safeIndex == 0)
                .accessibilityLabel("Previous month")

                VStack(spacing: 2) {
                    Text(currentMonth?.name ?? "")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Page \(safeIndex + 1) of \(months.count)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .frame(minWidth: 120)

                Button {
                    turn(to: safeIndex + 1, width: width)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(safeIndex < months.count - 1 ? Color.white : Color.white.opacity(0.25))
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(safeIndex >= months.count - 1)
                .accessibilityLabel("Next month")
            }
            .frame(height: 48)
        } else {
            Text("Drag the page across the spine to turn it")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.45))
                .frame(height: 48)
        }
    }

    // MARK: - Book

    private func book(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            pageStack(width: width, height: height)

            pages(width: width, height: height)
                .allowsHitTesting(isOpen && !isTurning)

            if !isOpen && coverAngle > -90 {
                cover(width: width, height: height)
                    .rotation3DEffect(
                        .degrees(coverAngle),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: .leading,
                        perspective: 0.42
                    )
                    .frame(width: width, height: height)
                    .clipped()
                    .shadow(color: .black.opacity(0.55), radius: 18, x: 12, y: 12)
                    .onTapGesture { openBook() }
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 18)
                            .onEnded { value in
                                if value.translation.width < -30 { openBook() }
                            }
                    )
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel("Open the \(String(year.year)) book")
                    .accessibilityHint("Shows the months of this year")
            }
        }
        .frame(width: width, height: height)
    }

    private func pageStack(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            pageShape
                .fill(Theme.paperShade.opacity(0.85))
                .frame(width: width - 8, height: height - 6)
                .offset(x: 9, y: 5)
            pageShape
                .fill(Theme.paper.opacity(0.9))
                .frame(width: width - 4, height: height - 3)
                .offset(x: 5, y: 2.5)
        }
        .frame(width: width, height: height)
    }

    private func pages(width: CGFloat, height: CGFloat) -> some View {
        let p = progress(width: width)
        return ZStack {
            if drag < 0, let next = month(at: safeIndex + 1) {
                page(next, position: safeIndex + 1, width: width, height: height)
            }
            if let current = currentMonth {
                let angle: CGFloat = drag < 0 ? -180 * p : 0
                page(current, position: safeIndex, width: width, height: height)
                    .rotation3DEffect(
                        .degrees(angle),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: .leading,
                        perspective: 0.42
                    )
                    .opacity(angle <= -90 ? 0 : 1)
                    .shadow(color: .black.opacity(drag < 0 ? 0.45 * (1 - p) : 0), radius: 16, x: 8, y: 8)
            }
            if drag > 0, let previous = month(at: safeIndex - 1) {
                let angle: CGFloat = -180 * (1 - p)
                page(previous, position: safeIndex - 1, width: width, height: height)
                    .rotation3DEffect(
                        .degrees(angle),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: .leading,
                        perspective: 0.42
                    )
                    .opacity(angle <= -90 ? 0 : 1)
                    .shadow(color: .black.opacity(0.45 * (1 - p)), radius: 18, x: 10, y: 8)
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .contentShape(Rectangle())
        .simultaneousGesture(pageDrag(width: width))
    }

    private func pageDrag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { value in
                guard isOpen, !isTurning else { return }
                // Leave the left edge to the back swipe.
                guard value.startLocation.x > 8 else { return }
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                var proposed = min(max(value.translation.width, -width), width)
                if (safeIndex == 0 && proposed > 0) || (safeIndex >= months.count - 1 && proposed < 0) {
                    proposed *= 0.18
                }
                drag = proposed
            }
            .onEnded { value in
                guard isOpen, !isTurning else { return }
                guard drag != 0 else { return }
                let translation = value.translation.width
                let predicted = value.predictedEndTranslation.width
                let threshold = width * 0.18
                if drag < 0, (translation < -threshold || predicted < -threshold), safeIndex < months.count - 1 {
                    finishTurn(to: safeIndex + 1, width: width)
                } else if drag > 0, (translation > threshold || predicted > threshold), safeIndex > 0 {
                    finishTurn(to: safeIndex - 1, width: width)
                } else {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        drag = 0
                    }
                }
            }
    }

    private func openBook() {
        guard !isOpen, !isOpening else { return }
        isOpening = true
        Haptics.open()
        if reduceMotion {
            isOpen = true
            isOpening = false
            coverAngle = 0
            Haptics.page()
            return
        }
        withAnimation(.easeInOut(duration: 0.6)) {
            coverAngle = -180
        } completion: {
            isOpen = true
            isOpening = false
            coverAngle = 0
            Haptics.page()
        }
    }

    private func turn(to newIndex: Int, width: CGFloat) {
        guard months.indices.contains(newIndex), !isTurning else { return }
        finishTurn(to: newIndex, width: width)
    }

    private func finishTurn(to newIndex: Int, width: CGFloat) {
        guard months.indices.contains(newIndex), !isTurning else { return }
        isTurning = true
        if reduceMotion {
            index = newIndex
            drag = 0
            isTurning = false
            Haptics.page()
            return
        }
        let target: CGFloat = newIndex > safeIndex ? -width : width
        withAnimation(.easeInOut(duration: 0.4)) {
            drag = target
        } completion: {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                index = newIndex
                drag = 0
            }
            isTurning = false
            Haptics.page()
        }
    }

    // MARK: - Cover

    private func cover(width: CGFloat, height: CGFloat) -> some View {
        let corner = width * 0.055
        return ZStack {
            LinearGradient(
                colors: [palette.back, palette.back.opacity(0.82), Color.black.opacity(0.55)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Cloth spine groove on the left.
            HStack(spacing: 0) {
                Rectangle()
                    .fill(Color.black.opacity(0.18))
                    .frame(width: width * 0.035)
                Rectangle()
                    .fill(Color.white.opacity(0.10))
                    .frame(width: 1.5)
                Spacer(minLength: 0)
            }

            // Inner embossed frame.
            RoundedRectangle(cornerRadius: corner * 0.7, style: .continuous)
                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1.5)
                .padding(width * 0.08)

            VStack(spacing: 10) {
                Text("PHOTOSFLIP")
                    .font(.system(size: max(width * 0.038, 11), weight: .heavy, design: .rounded))
                    .tracking(3.5)
                    .foregroundStyle(.white.opacity(0.72))
                Spacer(minLength: 0)
                Text(String(year.year))
                    .font(.system(size: width * 0.24, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 6, x: 0, y: 3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Rectangle()
                    .fill(Color.white.opacity(0.5))
                    .frame(width: width * 0.16, height: 1.5)
                Text("\(months.count) \(months.count == 1 ? "month" : "months") · \(Formatters.memories(year.assets.count))")
                    .font(.system(size: max(width * 0.04, 11), weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.82))
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Tap to open")
                        .font(.system(size: max(width * 0.04, 12), weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white.opacity(0.88))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.black.opacity(0.22)))
            }
            .padding(.vertical, height * 0.08)
            .padding(.horizontal, width * 0.09)
        }
        .frame(width: width, height: height)
        .clipShape(pageShape)
        .overlay(pageShape.strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
    }

    // MARK: - Page

    private func page(_ month: MonthGroup, position: Int, width: CGFloat, height: CGFloat) -> some View {
        let horizontal = width * 0.075
        let top = height * 0.06
        let bottom = height * 0.05
        let photoHeight = height * 0.545
        let titleFont = max(width * 0.145, 24)

        return ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.985, green: 0.97, blue: 0.935),
                    Color(red: 0.93, green: 0.90, blue: 0.84)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("MONTH \(String(format: "%02d", position + 1))")
                        .font(.system(size: max(width * 0.033, 10), weight: .heavy, design: .rounded))
                        .tracking(1.6)
                        .foregroundStyle(Theme.inkDim)
                    Spacer(minLength: 6)
                    Text(String(month.year))
                        .font(.system(size: max(width * 0.033, 10), weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.inkDim)
                }

                ZStack(alignment: .bottomLeading) {
                    PhotoThumb(asset: month.cover?.asset, maxPixel: 1000)
                    LinearGradient(
                        colors: [.clear, .black.opacity(0.12), .black.opacity(0.68)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text(month.name)
                            .font(.system(size: titleFont, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.45)
                        Text("\(month.days.count) \(month.days.count == 1 ? "day" : "days") · \(Formatters.items(month.assets.count))")
                            .font(.system(size: max(width * 0.04, 11), weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.86))
                            .lineLimit(1)
                    }
                    .padding(width * 0.065)
                }
                .frame(height: photoHeight)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: max(width * 0.045, 12), style: .continuous))
                .shadow(color: .black.opacity(0.25), radius: 10, x: 0, y: 6)
                .padding(.top, height * 0.035)

                Spacer(minLength: height * 0.02)

                HStack(alignment: .center, spacing: 10) {
                    Button {
                        Haptics.open()
                        onOpenDays(month)
                    } label: {
                        HStack(spacing: 7) {
                            Text("View \(month.days.count) \(month.days.count == 1 ? "day" : "days")")
                                .font(.system(size: max(width * 0.042, 13), weight: .bold, design: .rounded))
                            Image(systemName: "arrow.right")
                                .font(.system(size: max(width * 0.036, 11), weight: .heavy))
                        }
                        .foregroundStyle(Theme.paper)
                        .padding(.horizontal, width * 0.06)
                        .padding(.vertical, max(height * 0.024, 10))
                        .background(Capsule().fill(Theme.ink))
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityLabel("View the days of \(month.title)")

                    Spacer(minLength: 4)

                    Text("\(position + 1) / \(months.count)")
                        .font(.system(size: max(width * 0.037, 11), weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.inkDim)
                }
            }
            .padding(.horizontal, horizontal)
            .padding(.top, top)
            .padding(.bottom, bottom)

            // Shade at the spine.
            LinearGradient(
                colors: [.black.opacity(0.22), .black.opacity(0.06), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: width * 0.085)
            .frame(maxWidth: .infinity, alignment: .leading)
            .allowsHitTesting(false)
        }
        .frame(width: width, height: height)
        .clipShape(pageShape)
        .overlay(pageShape.strokeBorder(Theme.ink.opacity(0.08), lineWidth: 1))
        .id(month.id)
    }
}
