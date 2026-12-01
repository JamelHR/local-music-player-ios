import SwiftUI

@main
struct LocalMusicPlayerApp: App {
    @StateObject private var library = MusicLibrary.shared
    @StateObject private var player = PlayerManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(player)
                .onOpenURL { url in
                    Task { await library.importExternalFiles([url]) }
                }
        }
    }
}
