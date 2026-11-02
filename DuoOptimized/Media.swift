import SwiftUI

/// Shows an image from Assets.xcassets by name. If you haven't added that image yet,
/// it draws a colored placeholder, so the app always runs.
struct MediaImage: View {
    let name: String
    var seed: Int = 0
    var symbol: String = "photo"

    var body: some View {
        Rectangle()
            .fill(.clear)
            .overlay { fill.allowsHitTesting(false) }
            .clipped()
            .contentShape(Rectangle())   // keep taps inside the visible frame
    }

    @ViewBuilder private var fill: some View {
        if let image = UIImage(named: name) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            LinearGradient(
                colors: [Palette.color(seed), Palette.color(seed + 3).opacity(0.7)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay {
                Image(systemName: symbol)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(maxWidth: 48, maxHeight: 48)
                    .padding(10)
            }
        }
    }
}

struct Avatar: View {
    let name: String
    var seed: Int = 0
    var size: CGFloat = 36
    var ring = false

    var body: some View {
        MediaImage(name: name, seed: seed, symbol: "person.fill")
            .frame(width: size, height: size)
            .clipShape(Circle())
            .padding(ring ? 3 : 0)
            .overlay {
                if ring {
                    Circle().strokeBorder(
                        AngularGradient(colors: [.orange, .pink, .purple, .orange], center: .center),
                        lineWidth: 2
                    )
                }
            }
    }
}

enum Palette {
    private static let hues: [Double] = [0.02, 0.58, 0.75, 0.12, 0.45, 0.92, 0.33, 0.66]

    static func color(_ seed: Int) -> Color {
        Color(hue: hues[abs(seed) % hues.count], saturation: 0.6, brightness: 0.75)
    }
}
