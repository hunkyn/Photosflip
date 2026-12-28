import SwiftUI
import UIKit

enum Route: Hashable {
    case months(yearID: Int)
    case monthDays(yearID: Int, monthID: String)
    case day(yearID: Int, monthID: String, dayID: String)
}

/// Root of the app: Years -> Book of months -> Days -> Photos.
struct ContentView: View {
    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.scenePhase) private var scenePhase
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            rootView
                .navigationDestination(for: Route.self) { route in
                    destination(for: route)
                }
        }
        .preferredColorScheme(.dark)
        .task { await library.start() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await library.refresh() }
            }
        }
    }

    @ViewBuilder private var rootView: some View {
        switch library.access {
        case .loading:
            LoadingView()
        case .denied:
            PermissionView(restricted: false)
        case .restricted:
            PermissionView(restricted: true)
        case .empty:
            EmptyLibraryView()
        case .failed(let message):
            MessageView(title: "Could not read your library", message: message)
        case .allowed:
            YearCarouselView(years: library.years, isLimited: library.isLimited) { year in
                Haptics.open()
                path.append(.months(yearID: year.id))
            }
        }
    }

    @ViewBuilder private func destination(for route: Route) -> some View {
        switch route {
        case .months(let yearID):
            if let year = library.year(id: yearID) {
                MonthBookView(year: year) { month in
                    path.append(.monthDays(yearID: yearID, monthID: month.id))
                }
            } else {
                MissingView()
            }
        case .monthDays(let yearID, let monthID):
            if let year = library.year(id: yearID),
               let month = library.month(yearID: yearID, monthID: monthID) {
                MonthDaysView(year: year, month: month) { day in
                    path.append(.day(yearID: yearID, monthID: monthID, dayID: day.id))
                }
            } else {
                MissingView()
            }
        case .day(let yearID, let monthID, let dayID):
            if let year = library.year(id: yearID),
               let month = library.month(yearID: yearID, monthID: monthID),
               let day = library.day(yearID: yearID, monthID: monthID, dayID: dayID) {
                DayPhotosView(year: year, month: month, day: day)
            } else {
                MissingView()
            }
        }
    }
}

private struct LoadingView: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
                Text("Reading your library…")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct PermissionView: View {
    let restricted: Bool

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Text("Photosflip needs your photos")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Text(restricted
                     ? "Photo access is turned off for this device. You can change this in Settings."
                     : "Allow access to your photo library to browse your photos and videos by year, month, and day. Nothing leaves your device.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                if !restricted {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("Open Settings")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(.white))
                    }
                    .buttonStyle(PressableButtonStyle())
                    .padding(.top, 6)
                }
            }
            .padding(.vertical, 40)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct EmptyLibraryView: View {
    @EnvironmentObject private var library: PhotoLibrary

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "photo.stack")
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Text("No photos yet")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("Add photos or videos to the Photos app, then come back.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Button {
                    Task { await library.refresh() }
                } label: {
                    Text("Check again")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressableButtonStyle())
                .padding(.top, 6)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct MessageView: View {
    let title: String
    let message: String

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 12) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct MissingView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                Text("This part of your library changed")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Button {
                    dismiss()
                } label: {
                    Text("Go back")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressableButtonStyle())
            }
            .padding(.horizontal, 32)
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
