import AVFAudio
import SwiftUI

@main
struct PhotosflipApp: App {
    @StateObject private var library = PhotoLibrary()

    init() {
        // Play video sound even when the silent switch is on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
        }
    }
}
