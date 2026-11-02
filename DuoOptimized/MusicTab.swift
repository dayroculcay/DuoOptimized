import SwiftUI

// MARK: - Player model (shared by every layout, so the song keeps going through a fold)

@MainActor
@Observable
final class MusicPlayer {
    var album: Album = Sample.albums[0]
    var trackIndex = 0
    var isPlaying = false
    var progress: Double = 0.18   // 0…1

    var track: Track { album.tracks[trackIndex] }
    var upNext: [Track] { Array(album.tracks.dropFirst(trackIndex + 1)) }

    func play(_ album: Album, at index: Int = 0) {
        self.album = album
        trackIndex = index
        progress = 0
        isPlaying = true
    }

    func togglePlay() { isPlaying.toggle() }

    func next() {
        trackIndex = (trackIndex + 1) % album.tracks.count
        progress = 0
    }

    func previous() {
        if progress > 0.1 {
            progress = 0
        } else {
            trackIndex = (trackIndex - 1 + album.tracks.count) % album.tracks.count
            progress = 0
        }
    }

    /// Called once a second. There is no real audio; this just moves the progress bar.
    func tick() {
        guard isPlaying else { return }
        progress += 1 / Double(track.seconds)
        if progress >= 1 { next() }
    }
}

// MARK: - Tab

struct MusicTab: View {
    @Environment(\.posture) private var posture
    @State private var player = MusicPlayer()
    @State private var openAlbum: Album?
    @State private var showNowPlaying = false

    var body: some View {
        Group {
            switch posture {
            case .closed:   closedLayout
            case .open:     openLayout
            case .tabletop: tabletopLayout
            }
        }
        .environment(player)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                player.tick()
            }
        }
        .onChange(of: posture) { showNowPlaying = false }
    }

    // CLOSED: library list + mini player; tap the mini player for a full-screen sheet.
    private var closedLayout: some View {
        NavigationStack {
            LibraryList { openAlbum = $0 }
                .navigationTitle("Your Library")
                .navigationDestination(item: $openAlbum) { AlbumDetail(album: $0) }
        }
        .safeAreaInset(edge: .bottom) {
            MiniPlayer { showNowPlaying = true }
                .padding(.horizontal, 8)
                .padding(.bottom, 4)
        }
        .sheet(isPresented: $showNowPlaying) {
            NowPlayingFull()
                .environment(player)
                .presentationDragIndicator(.visible)
        }
    }

    // OPEN: browse on the left, Now Playing always visible on the right. No sheet needed.
    private var openLayout: some View {
        SplitAtHinge {
            NavigationStack {
                LibraryList { openAlbum = $0 }
                    .navigationTitle("Your Library")
                    .navigationDestination(item: $openAlbum) { AlbumDetail(album: $0) }
            }
        } trailing: {
            NowPlayingFull()
        }
    }

    // TABLETOP: artwork on top (to look at), controls + queue on the bottom (to touch).
    private var tabletopLayout: some View {
        StackAtHinge {
            HStack(spacing: 24) {
                NowPlayingArtwork()
                NowPlayingTitle()
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AlbumBackdrop())
            .environment(\.colorScheme, .dark)
        } bottom: {
            VStack(spacing: 0) {
                NowPlayingControls().padding()
                Divider()
                QueueList()
            }
        }
    }
}

// MARK: - Library

struct LibraryList: View {
    let onOpen: (Album) -> Void
    @Environment(MusicPlayer.self) private var player
    @State private var filter = "All"

    private var albums: [Album] {
        filter == "All" ? Sample.albums : Sample.albums.filter { $0.kind == filter }
    }

    var body: some View {
        List {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(["All", "Playlist", "Album"], id: \.self) { option in
                        Button(option == "All" ? "All" : option + "s") { filter = option }
                            .buttonStyle(.plain)
                            .font(.subheadline)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(filter == option ? Color.green : Color.secondary.opacity(0.15), in: Capsule())
                            .foregroundStyle(filter == option ? Color.black : Color.primary)
                    }
                }
            }
            .listRowSeparator(.hidden)

            ForEach(albums) { album in
                Button { onOpen(album) } label: {
                    HStack(spacing: 12) {
                        MediaImage(name: album.art, seed: album.id, symbol: "music.note")
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(album.title)
                                .font(.body.weight(.medium))
                                .foregroundStyle(player.album.id == album.id ? Color.green : Color.primary)
                            Text("\(album.kind) · \(album.artist)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .listStyle(.plain)
    }
}

struct AlbumDetail: View {
    let album: Album
    @Environment(MusicPlayer.self) private var player

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                MediaImage(name: album.art, seed: album.id, symbol: "music.note")
                    .aspectRatio(1, contentMode: .fit)
                    .frame(width: 220)
                    .shadow(radius: 16, y: 8)
                    .padding(.top, 12)

                VStack(spacing: 4) {
                    Text(album.title).font(.title2.weight(.bold))
                    Text(album.artist).font(.subheadline).foregroundStyle(.secondary)
                    Text("\(album.kind) · \(album.tracks.count) songs").font(.caption).foregroundStyle(.secondary)
                }

                HStack {
                    Spacer()
                    Button { player.play(album) } label: {
                        Image(systemName: "play.fill")
                            .font(.title2)
                            .foregroundStyle(.black)
                            .frame(width: 56, height: 56)
                            .background(Color.green, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)

                LazyVStack(spacing: 0) {
                    ForEach(album.tracks) { track in
                        let isCurrent = player.album.id == album.id && player.trackIndex == track.id
                        Button { player.play(album, at: track.id) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title)
                                        .foregroundStyle(isCurrent ? Color.green : Color.primary)
                                    Text(album.artist).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if isCurrent && player.isPlaying {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .foregroundStyle(.green)
                                        .symbolEffect(.variableColor.iterative)
                                }
                                Text(track.length)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .background(
            LinearGradient(colors: [Palette.color(album.id).opacity(0.5), .clear],
                           startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
        )
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Now Playing pieces (reused by every posture)

struct NowPlayingFull: View {
    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 12)
            NowPlayingArtwork().padding(.horizontal, 12)
            NowPlayingTitle()
            NowPlayingControls()
            Spacer(minLength: 12)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AlbumBackdrop())
        .environment(\.colorScheme, .dark)
    }
}

struct NowPlayingArtwork: View {
    @Environment(MusicPlayer.self) private var player

    var body: some View {
        MediaImage(name: player.album.art, seed: player.album.id, symbol: "music.note")
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .shadow(radius: 20, y: 10)
            .scaleEffect(player.isPlaying ? 1 : 0.9)
            .animation(.spring(duration: 0.4), value: player.isPlaying)
    }
}

struct NowPlayingTitle: View {
    @Environment(MusicPlayer.self) private var player
    @State private var liked = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(player.track.title).font(.title2.weight(.bold)).lineLimit(1)
                Text(player.album.artist).foregroundStyle(.secondary)
            }
            Spacer()
            Button { liked.toggle() } label: {
                Image(systemName: liked ? "checkmark.circle.fill" : "plus.circle")
                    .font(.title2)
                    .foregroundStyle(liked ? Color.green : Color.primary)
            }
            .buttonStyle(.plain)
        }
    }
}

struct NowPlayingControls: View {
    @Environment(MusicPlayer.self) private var player

    var body: some View {
        @Bindable var player = player
        VStack(spacing: 12) {
            Slider(value: $player.progress, in: 0...1)
                .tint(.primary)
            HStack {
                Text(formatTime(player.progress * Double(player.track.seconds)))
                Spacer()
                Text("-" + formatTime((1 - player.progress) * Double(player.track.seconds)))
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)

            HStack {
                Image(systemName: "shuffle").foregroundStyle(.secondary)
                Spacer()
                Button { player.previous() } label: {
                    Image(systemName: "backward.end.fill").font(.title)
                }
                Spacer()
                Button { player.togglePlay() } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 64))
                        .contentTransition(.symbolEffect(.replace))
                }
                Spacer()
                Button { player.next() } label: {
                    Image(systemName: "forward.end.fill").font(.title)
                }
                Spacer()
                Image(systemName: "repeat").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
    }
}

struct MiniPlayer: View {
    var onExpand: () -> Void
    @Environment(MusicPlayer.self) private var player

    var body: some View {
        HStack(spacing: 10) {
            MediaImage(name: player.album.art, seed: player.album.id, symbol: "music.note")
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 4))
            VStack(alignment: .leading, spacing: 2) {
                Text(player.track.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(player.album.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Button { player.togglePlay() } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title3)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
        }
        .padding(8)
        .background(Palette.color(player.album.id).opacity(0.9).gradient, in: RoundedRectangle(cornerRadius: 10))
        .overlay(alignment: .bottom) {
            GeometryReader { geo in
                Capsule()
                    .fill(.white)
                    .frame(width: geo.size.width * player.progress, height: 2)
            }
            .frame(height: 2)
            .padding(.horizontal, 8)
        }
        .environment(\.colorScheme, .dark)
        .contentShape(Rectangle())
        .onTapGesture(perform: onExpand)
    }
}

struct QueueList: View {
    @Environment(MusicPlayer.self) private var player

    var body: some View {
        List {
            Section("Next from \(player.album.title)") {
                ForEach(player.upNext) { track in
                    Button { player.play(player.album, at: track.id) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(track.title)
                                Text(player.album.artist).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(track.length).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.plain)
    }
}

struct AlbumBackdrop: View {
    @Environment(MusicPlayer.self) private var player

    var body: some View {
        LinearGradient(colors: [Palette.color(player.album.id), .black],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.6), value: player.album.id)
    }
}
