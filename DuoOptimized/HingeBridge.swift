import Foundation

// Xcode 27.1 / iOS 27.1 adds hinge APIs for iPhone Duo (UIHingeInteraction, UIHinge).
// I couldn't confirm their exact signatures from public sources, so this file is the
// single place to connect them: look the types up in Xcode's Developer Documentation,
// then call `hingeDidChange` from whatever callback they provide.
//
// Until that's wired up, tabletop mode works through the posture badge (top-right),
// which is also handy for the live demo because it's predictable.

extension PostureSettings {
    /// - Parameters:
    ///   - angleDegrees: 180 = flat open, 0 = closed.
    ///   - hingeIsHorizontal: true when the phone is turned so the fold runs left-to-right
    ///     (the "laptop on a table" position).
    func hingeDidChange(angleDegrees: Double, hingeIsHorizontal: Bool) {
        hingeSaysTabletop = hingeIsHorizontal && (60...130).contains(angleDegrees)
    }
}
