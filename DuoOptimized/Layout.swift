import SwiftUI

// MARK: - Posture

/// The three ways a passport-style foldable is used.
enum Posture: String, CaseIterable, Identifiable {
    case closed     // outer 5.4" screen: behave like a normal phone
    case open       // inner 7.6" screen, flat: two panes, split at the hinge
    case tabletop   // half-open, hinge horizontal: content on top, controls on the bottom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .closed:   "Closed"
        case .open:     "Open"
        case .tabletop: "Tabletop"
        }
    }

    var symbol: String {
        switch self {
        case .closed:   "iphone"
        case .open:     "book"
        case .tabletop: "laptopcomputer"
        }
    }
}

extension EnvironmentValues {
    /// Every screen reads this instead of asking "what device am I on?"
    @Entry var posture: Posture = .closed
}

// MARK: - Deciding the posture

@MainActor
@Observable
final class PostureSettings {
    /// Set from the HUD during a live demo to force a layout.
    var override: Posture?
    /// Set by the hinge API (see HingeBridge.swift).
    var hingeSaysTabletop = false
    /// Turn off before presenting if you don't want the badge on screen.
    var showHUD = true

    /// The outer screen's short side is ~375–420 pt; the inner screen's is well above this.
    /// Check the size readout in the HUD on the simulator and tune if needed.
    static let openThreshold: CGFloat = 500

    func resolve(for size: CGSize) -> Posture {
        if let override { return override }
        if hingeSaysTabletop { return .tabletop }
        // Use the SHORT side so a closed phone in landscape still counts as closed.
        return min(size.width, size.height) >= Self.openThreshold ? .open : .closed
    }
}

/// Measures the window once at the top of the app and publishes the posture.
struct PostureReader<Content: View>: View {
    @Environment(PostureSettings.self) private var settings
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        GeometryReader { geo in
            let posture = settings.resolve(for: geo.size)
            content
                .environment(\.posture, posture)
                .overlay(alignment: .topTrailing) {
                    if settings.showHUD {
                        PostureHUD(posture: posture, size: geo.size)
                            .padding(.trailing, 12)
                    }
                }
                .animation(.smooth(duration: 0.35), value: posture)
        }
    }
}

// MARK: - Hinge-aware containers

/// Left | right panes that meet exactly at the fold, so nothing important sits on the crease.
struct SplitAtHinge<Leading: View, Trailing: View>: View {
    private let leading: Leading
    private let trailing: Trailing

    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 0) {
            leading.frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            trailing.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Top / bottom halves for tabletop: watch on top, touch on the bottom.
struct StackAtHinge<Top: View, Bottom: View>: View {
    private let top: Top
    private let bottom: Bottom

    init(@ViewBuilder top: () -> Top, @ViewBuilder bottom: () -> Bottom) {
        self.top = top()
        self.bottom = bottom()
    }

    var body: some View {
        VStack(spacing: 0) {
            top.frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            bottom.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Demo HUD

/// Small badge showing the current posture and window size. Tap it to force a posture.
/// Forcing "Closed" while the phone is open shows what an UNOPTIMIZED app looks like.
struct PostureHUD: View {
    let posture: Posture
    let size: CGSize
    @Environment(PostureSettings.self) private var settings

    var body: some View {
        Menu {
            Picker("Posture", selection: Binding(
                get: { settings.override },
                set: { settings.override = $0 }
            )) {
                Label("Automatic", systemImage: "sparkles").tag(Posture?.none)
                ForEach(Posture.allCases) { p in
                    Label(p.label, systemImage: p.symbol).tag(Posture?.some(p))
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: posture.symbol)
                Text(posture.label)
                if settings.override != nil {
                    Text("forced").foregroundStyle(.orange)
                }
                Text(verbatim: "\(Int(size.width))×\(Int(size.height))")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
        }
    }
}
