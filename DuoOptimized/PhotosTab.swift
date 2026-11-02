import SwiftUI

struct PhotosTab: View {
    @Environment(\.posture) private var posture
    @State private var liked: Set<Int> = []
    /// The post whose comments are open. Survives a fold:
    /// a comments SHEET on the closed phone becomes the RIGHT PANE when you open it.
    @State private var selected: Post?

    var body: some View {
        switch posture {
        case .closed:   closedLayout
        case .open:     openLayout
        case .tabletop: tabletopLayout
        }
    }

    // CLOSED: the familiar single-column feed; comments slide up as a sheet.
    private var closedLayout: some View {
        NavigationStack {
            PhotoFeed(liked: $liked) { selected = $0 }
                .navigationTitle("Photos")
                .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(item: $selected) { post in
            CommentsPanel(post: post)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // OPEN: feed on the left; Explore grid or the open post's comments on the right.
    private var openLayout: some View {
        SplitAtHinge {
            NavigationStack {
                PhotoFeed(liked: $liked) { selected = $0 }
                    .navigationTitle("Photos")
                    .navigationBarTitleDisplayMode(.inline)
            }
        } trailing: {
            NavigationStack {
                Group {
                    if let post = selected {
                        CommentsPanel(post: post, showsImage: true)
                            .id(post.id)
                            .toolbar {
                                ToolbarItem(placement: .topBarLeading) {
                                    Button("Explore", systemImage: "chevron.left") { selected = nil }
                                }
                            }
                    } else {
                        ExploreGrid { selected = $0 }
                    }
                }
                .navigationTitle(selected == nil ? "Explore" : "Comments")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    // TABLETOP: swipe photos on the top half, read/write comments on the bottom half.
    private var tabletopLayout: some View {
        let current = selected ?? Sample.posts[0]
        return StackAtHinge {
            TabView(selection: Binding(
                get: { current.id },
                set: { id in selected = Sample.posts.first { $0.id == id } }
            )) {
                ForEach(Sample.posts) { post in
                    MediaImage(name: post.image, seed: post.id)
                        .aspectRatio(4 / 5, contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .tag(post.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .background(Color.black)
        } bottom: {
            CommentsPanel(post: current)
                .id(current.id)
        }
    }
}

// MARK: - Feed

struct PhotoFeed: View {
    @Binding var liked: Set<Int>
    let onComments: (Post) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                StoriesRow()
                Divider()
                ForEach(Sample.posts) { post in
                    PostCard(post: post, isLiked: binding(for: post.id)) { onComments(post) }
                }
            }
            .padding(.vertical, 8)
        }
    }

    private func binding(for id: Int) -> Binding<Bool> {
        Binding(
            get: { liked.contains(id) },
            set: { isOn in
                if isOn { liked.insert(id) } else { liked.remove(id) }
            }
        )
    }
}

struct StoriesRow: View {
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(Sample.posts) { post in
                    VStack(spacing: 6) {
                        Avatar(name: post.avatar, seed: post.id, size: 62, ring: true)
                        Text(post.username)
                            .font(.caption2)
                            .lineLimit(1)
                            .frame(width: 70)
                    }
                }
            }
            .padding(.horizontal, 12)
        }
    }
}

struct PostCard: View {
    let post: Post
    @Binding var isLiked: Bool
    var onComments: () -> Void
    @State private var showBurst = false
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Avatar(name: post.avatar, seed: post.id, size: 34, ring: true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(post.username).font(.subheadline.weight(.semibold))
                    Text(post.location).font(.caption)
                }
                Spacer()
                Image(systemName: "ellipsis")
            }
            .padding(.horizontal, 12)

            MediaImage(name: post.image, seed: post.id)
                .aspectRatio(4 / 5, contentMode: .fit)
                .overlay {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 90))
                        .foregroundStyle(.white)
                        .shadow(radius: 10)
                        .scaleEffect(showBurst ? 1 : 0.4)
                        .opacity(showBurst ? 1 : 0)
                }
                .onTapGesture(count: 2) { likeWithBurst() }

            HStack(spacing: 16) {
                Button { isLiked.toggle() } label: {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .foregroundStyle(isLiked ? Color.red : Color.primary)
                        .symbolEffect(.bounce, value: isLiked)
                }
                Button(action: onComments) { Image(systemName: "bubble.right") }
                Image(systemName: "paperplane")
                Spacer()
                Button { saved.toggle() } label: {
                    Image(systemName: saved ? "bookmark.fill" : "bookmark")
                }
            }
            .font(.title3)
            .buttonStyle(.plain)
            .padding(.horizontal, 12)

            VStack(alignment: .leading, spacing: 4) {
                Text("\(post.likes + (isLiked ? 1 : 0)) likes")
                    .font(.subheadline.weight(.semibold))
                Text("\(Text(post.username).fontWeight(.semibold)) \(post.caption)")
                    .font(.subheadline)
                Button("View all \(post.comments.count) comments", action: onComments)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
        }
    }

    private func likeWithBurst() {
        isLiked = true
        withAnimation(.spring(duration: 0.3)) { showBurst = true }
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            withAnimation(.easeOut(duration: 0.25)) { showBurst = false }
        }
    }
}

// MARK: - Right pane / bottom half

struct ExploreGrid: View {
    let onSelect: (Post) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) {
                ForEach(Sample.posts) { post in
                    Button { onSelect(post) } label: {
                        MediaImage(name: post.image, seed: post.id)
                            .aspectRatio(1, contentMode: .fit)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct CommentsPanel: View {
    let post: Post
    var showsImage = false
    @State private var draft = ""
    @State private var added: [Comment] = []

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if showsImage {
                        MediaImage(name: post.image, seed: post.id)
                            .aspectRatio(4 / 5, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    CommentRow(username: post.username, avatar: post.avatar, seed: post.id, text: post.caption)
                    Divider()
                    ForEach(post.comments + added) { comment in
                        CommentRow(username: comment.username,
                                   avatar: "commenter-\(comment.username)",
                                   seed: comment.id,
                                   text: comment.text)
                    }
                }
                .padding()
            }

            Divider()
            HStack(spacing: 10) {
                Avatar(name: "me", seed: 7, size: 32)
                TextField("Add a comment…", text: $draft)
                    .onSubmit(send)
                Button("Post", action: send)
                    .fontWeight(.semibold)
                    .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding()
        }
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        added.append(Comment(id: 10_000 + added.count, username: "you", text: text))
        draft = ""
    }
}

struct CommentRow: View {
    let username: String
    let avatar: String
    let seed: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Avatar(name: avatar, seed: seed, size: 32)
            Text("\(Text(username).fontWeight(.semibold)) \(text)")
                .font(.subheadline)
            Spacer(minLength: 0)
        }
    }
}
