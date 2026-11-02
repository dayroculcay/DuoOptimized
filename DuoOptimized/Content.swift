import Foundation

// Edit the titles/names here to match your screenshots.
// Image names are derived from ids, so "video3" in Assets.xcassets is the thumbnail for id 3.

// MARK: - Models

struct VideoItem: Identifiable, Hashable {
    let id: Int
    let title: String
    let channel: String
    let views: String
    let age: String
    let duration: String

    var thumbnail: String { "video\(id)" }      // Assets: video1 … video8
    var videoFile: String { "video\(id)" }      // optional bundle file: video1.mp4 …
    var channelAvatar: String { "channel\(id)" } // Assets: channel1 … channel8
}

struct Track: Identifiable, Hashable {
    let id: Int          // also its position in the album
    let title: String
    let seconds: Int
    var length: String { formatTime(Double(seconds)) }
}

struct Album: Identifiable, Hashable {
    let id: Int
    let title: String
    let artist: String
    let kind: String     // "Playlist" or "Album"
    let tracks: [Track]
    var art: String { "album\(id)" }            // Assets: album1 … album6
}

struct Comment: Identifiable, Hashable {
    let id: Int
    let username: String
    let text: String
}

struct Post: Identifiable, Hashable {
    let id: Int
    let username: String
    let location: String
    let caption: String
    let likes: Int
    let comments: [Comment]
    var image: String { "post\(id)" }           // Assets: post1 … post6
    var avatar: String { "avatar\(id)" }        // Assets: avatar1 … avatar6
}

func formatTime(_ seconds: Double) -> String {
    let s = max(0, Int(seconds))
    return String(format: "%d:%02d", s / 60, s % 60)
}

// MARK: - Sample data

enum Sample {
    static let videos: [VideoItem] = [
        .init(id: 1, title: "I built an app for a foldable phone in 24 hours", channel: "Code Garage", views: "182K views", age: "2 days ago", duration: "18:42"),
        .init(id: 2, title: "The minimal desk setup that finally stuck", channel: "Desk Notes", views: "1.2M views", age: "1 week ago", duration: "11:05"),
        .init(id: 3, title: "Street food tour: 12 dishes in one night", channel: "Wanderplate", views: "640K views", age: "3 weeks ago", duration: "14:27"),
        .init(id: 4, title: "How your phone decides which app gets the CPU", channel: "Low Level Lane", views: "98K views", age: "5 days ago", duration: "21:10"),
        .init(id: 5, title: "Lo-fi beats to code to", channel: "Night Shift Radio", views: "3.4M views", age: "1 year ago", duration: "1:02:15"),
        .init(id: 6, title: "Testing every foldable phone of 2026", channel: "Gadget Bench", views: "2.1M views", age: "4 days ago", duration: "16:58"),
        .init(id: 7, title: "Making ramen from scratch (48 hours)", channel: "Broth Theory", views: "870K views", age: "2 weeks ago", duration: "23:40"),
        .init(id: 8, title: "SwiftUI layouts in 10 minutes", channel: "Swift Sprint", views: "45K views", age: "1 day ago", duration: "10:12"),
    ]

    static let albums: [Album] = [
        .init(id: 1, title: "Late Night Coding", artist: "Made for you", kind: "Playlist",
              tracks: tracks(["Compile Error", "Midnight Merge", "Soft Reboot", "Stack Overflow", "Night Build", "Final Commit"], seed: 1)),
        .init(id: 2, title: "Golden Hour", artist: "The Sundays Club", kind: "Album",
              tracks: tracks(["Overture", "Golden Hour", "Paper Sun", "Linger", "Slow Drive", "Afterglow"], seed: 2)),
        .init(id: 3, title: "Gym Rotation", artist: "Made for you", kind: "Playlist",
              tracks: tracks(["Warm Up", "Max Effort", "Second Wind", "Drop Set", "Cooldown", "Recovery"], seed: 3)),
        .init(id: 4, title: "Neon Rivers", artist: "Kaito Vale", kind: "Album",
              tracks: tracks(["Neon Rivers", "Static Heart", "Glass City", "Signal", "Ultraviolet", "Home"], seed: 4)),
        .init(id: 5, title: "Fresh Finds Mix", artist: "Made for you", kind: "Playlist",
              tracks: tracks(["New Light", "Coastline", "Daydream", "Lanterns", "Polaroid", "Tidal"], seed: 5)),
        .init(id: 6, title: "Paper Planes", artist: "Marisol & the Tide", kind: "Album",
              tracks: tracks(["Paper Planes", "Undertow", "Sea Glass", "Harbor", "Letters", "Low Tide"], seed: 6)),
    ]

    static let posts: [Post] = [
        .init(id: 1, username: "jordan.shoots", location: "Brooklyn Bridge Park", caption: "golden hour never misses 🌇", likes: 2481, comments: comments(for: 1)),
        .init(id: 2, username: "foodbymika", location: "Philadelphia, PA", caption: "this one deserved its own post", likes: 913, comments: comments(for: 2)),
        .init(id: 3, username: "trail.tess", location: "Delaware Water Gap", caption: "6 miles for this view. worth it.", likes: 1530, comments: comments(for: 3)),
        .init(id: 4, username: "ny.skyline.daily", location: "New York, NY", caption: "fog rolled in at 6am", likes: 8204, comments: comments(for: 4)),
        .init(id: 5, username: "studio.ren", location: "Princeton, NJ", caption: "new desk, same chaos", likes: 377, comments: comments(for: 5)),
        .init(id: 6, username: "coastal.kai", location: "Asbury Park, NJ", caption: "last beach day of the year 🌊", likes: 1196, comments: comments(for: 6)),
    ]

    // MARK: helpers

    private static func tracks(_ titles: [String], seed: Int) -> [Track] {
        titles.enumerated().map { index, title in
            Track(id: index, title: title, seconds: 150 + (index * 37 + seed * 23) % 120)
        }
    }

    private static func comments(for postID: Int) -> [Comment] {
        let lines = [
            ("alex.m", "this is unreal 🔥"),
            ("sam_draws", "need to go here asap"),
            ("priya.k", "the colors 😍"),
            ("devon.r", "saving this"),
            ("lena.travels", "how did you get this shot??"),
        ]
        return lines.enumerated().map { i, line in
            Comment(id: postID * 100 + i, username: line.0, text: line.1)
        }
    }
}
