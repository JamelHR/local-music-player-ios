import SwiftUI

struct ContentView: View {
    @EnvironmentObject var library: MusicLibrary
    @EnvironmentObject var player: PlayerManager
    @State private var showNowPlaying = false
    @State private var showImport = false

    var body: some View {
        NavigationStack {
            LibraryView(showNowPlaying: $showNowPlaying, showImport: $showImport)
                .navigationDestination(for: LibraryCategory.self) { category in
                    SongsView(category: category)
                }
        }
        .safeAreaInset(edge: .bottom) {
            if player.currentSong != nil {
                MiniPlayer { showNowPlaying = true }
            }
        }
        .fullScreenCover(isPresented: $showNowPlaying) {
            NowPlayingView()
        }
        .sheet(isPresented: $showImport) {
            ImportView()
        }
    }
}
