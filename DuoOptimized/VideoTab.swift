import SwiftUI
import AVKit

// MARK: - Playback model
// Lives ABOVE the posture switch, so folding/unfolding mid-video keeps playing
// instead of restarting. This is the main "state vs. layout" talking point.

@MainActor
@Observable
final class VideoPlayback {
    private(set) var player: AVPlayer?
    private(set) var currentID: Int?

    func load(_ item: VideoItem) {
        guard currentID != item.id else { return }   // same video → keep playing
        player?.pause()
        currentID = item.id
        if let url = Bundle.main.url(forResource: item.videoFile, withExtension: "mp4") {
            let newPlayer = AVPlayer(url: url)
            player = newPlayer
            newPlayer.play()
        } else {
            player = nil   // no clip bundled → show the thumbnail instead
        }
    }

    func stop() {
        player?.pause()
        player = nil
        currentID = nil
    }
}

// MARK: - Tab

struct VideoTab: View {
    @Environment(\.posture) private var posture
    @State private var selected: VideoItem?
    @State private var playback = VideoPlayback()

    var body: some View {
        Group {
            switch posture {
            case .closed:   closedLayout
            case .open:     openLayout
            case .tabletop: tabletopLayout
            }
        }
        .environment(playback)
        .onChange(of: selected) { _, newValue in
            if newValue == nil { playback.stop() }
        }
        .onChange(of: posture, initial: true) { _, newPosture in
            if newPosture == .tabletop && selected == nil {
                selected = Sample.videos.first
            }
        }
    }

    // CLOSED: one-column feed; tapping a video pushes a watch page.
    private var closedLayout: some View {
        NavigationStack {
            VideoFeed(columns: 1) { selected = $0 }
                .navigationTitle("Home")
                .navigationDestination(item: $selected) { item in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            PlayerSurface(item: item)
                            VideoInfo(item: item).padding()
                            UpNextList(current: item) { selected = $0 }
                        }
                    }
                    .navigationBarTitleDisplayMode(.inline)
                }
        }
    }

    // OPEN: feed becomes a two-column grid. Watching splits player | up next at the hinge.
    private var openLayout: some View {
        NavigationStack {
            Group {
                if let item = selected {
                    SplitAtHinge {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 0) {
                                PlayerSurface(item: item)
                                VideoInfo(item: item).padding()
                            }
                        }
                    } trailing: {
                        ScrollView {
                            UpNextList(current: item) { selected = $0 }
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Feed", systemImage: "chevron.left") { selected = nil }
                        }
                    }
                } else {
                    VideoFeed(columns: 2) { selected = $0 }
                        .navigationTitle("Home")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // TABLETOP: video fills the top half, everything you touch is on the bottom half.
    private var tabletopLayout: some View {
        let item = selected ?? Sample.videos[0]
        return StackAtHinge {
            PlayerSurface(item: item, fillsSpace: true)
        } bottom: {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VideoInfo(item: item).padding()
                    UpNextList(current: item) { selected = $0 }
                }
            }
        }
    }
}

// MARK: - Feed

struct VideoFeed: View {
    let columns: Int
    let onSelect: (VideoItem) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: columns),
                spacing: 24
            ) {
                ForEach(Sample.videos) { video in
                    Button { onSelect(video) } label: {
                        VideoCard(item: video, inset: columns > 1)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, columns > 1 ? 16 : 0)
            .padding(.vertical, 8)
        }
    }
}

struct VideoCard: View {
    let item: VideoItem
    var inset = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MediaImage(name: item.thumbnail, seed: item.id, symbol: "play.rectangle")
                .aspectRatio(16 / 9, contentMode: .fit)
                .overlay(alignment: .bottomTrailing) {
                    Text(item.duration)
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(.white)
                        .padding(6)
                }
                .clipShape(RoundedRectangle(cornerRadius: inset ? 12 : 0))

            HStack(alignment: .top, spacing: 12) {
                Avatar(name: item.channelAvatar, seed: item.id, size: 36)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                    Text("\(item.channel) · \(item.views) · \(item.age)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "ellipsis")
                    .rotationEffect(.degrees(90))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, inset ? 0 : 12)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Watch page pieces

struct PlayerSurface: View {
    let item: VideoItem
    var fillsSpace = false
    @Environment(VideoPlayback.self) private var playback

    var body: some View {
        content
            .aspectRatio(16 / 9, contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: fillsSpace ? .infinity : nil)
            .background(Color.black)
            .task(id: item.id) { playback.load(item) }
    }

    @ViewBuilder private var content: some View {
        if let player = playback.player, playback.currentID == item.id {
            VideoPlayer(player: player)
        } else {
            MediaImage(name: item.thumbnail, seed: item.id, symbol: "play.rectangle")
                .overlay {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.white.opacity(0.9))
                        .shadow(radius: 8)
                }
        }
    }
}

struct VideoInfo: View {
    let item: VideoItem
    @State private var liked = false
    @State private var subscribed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(item.title).font(.title3.weight(.bold))
            Text("\(item.views) · \(item.age)")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Avatar(name: item.channelAvatar, seed: item.id, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.channel).font(.subheadline.weight(.semibold))
                    Text("248K subscribers").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(subscribed ? "Subscribed" : "Subscribe") { subscribed.toggle() }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(subscribed ? Color.gray : Color.primary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Chip(title: liked ? "Liked" : "Like",
                         symbol: liked ? "hand.thumbsup.fill" : "hand.thumbsup") { liked.toggle() }
                    Chip(title: "Share", symbol: "arrowshape.turn.up.right") {}
                    Chip(title: "Save", symbol: "bookmark") {}
                    Chip(title: "Clip", symbol: "scissors") {}
                }
            }
        }
    }
}

struct Chip: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.secondary.opacity(0.15), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct UpNextList: View {
    let current: VideoItem
    let onSelect: (VideoItem) -> Void

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 14) {
            Text("Up next")
                .font(.headline)
                .padding(.horizontal)
            ForEach(Sample.videos.filter { $0.id != current.id }) { video in
                Button { onSelect(video) } label: {
                    HStack(alignment: .top, spacing: 10) {
                        MediaImage(name: video.thumbnail, seed: video.id, symbol: "play.rectangle")
                            .aspectRatio(16 / 9, contentMode: .fit)
                            .frame(width: 150)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(video.title).font(.subheadline.weight(.medium)).lineLimit(2)
                            Text(video.channel).font(.caption).foregroundStyle(.secondary)
                            Text("\(video.views) · \(video.age)").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical)
    }
}
