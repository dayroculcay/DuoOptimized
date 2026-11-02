import SwiftUI

@main
struct DuoOptimizedApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

/// Three "apps" in one binary. Every tab reads the same `posture` value from the
/// environment, so the fold logic lives in one place (Layout.swift) instead of
/// being re-implemented in every screen.
struct RootView: View {
    @State private var settings = PostureSettings()

    var body: some View {
        PostureReader {
            TabView {
                Tab("Video", systemImage: "play.rectangle.fill") { VideoTab() }
                Tab("Music", systemImage: "music.note") { MusicTab() }
                Tab("Photos", systemImage: "camera") { PhotosTab() }
            }
        }
        .environment(settings)
    }
}
