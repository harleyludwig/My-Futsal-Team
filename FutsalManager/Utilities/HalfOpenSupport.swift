import SwiftUI

// MARK: - Environment

private struct HalfOpenKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    /// `true` when the device hinge is partially open (iPhone Duo table-top posture).
    /// Fed by `View.observesHalfOpen()` applied once at the app root.
    var isHalfOpen: Bool {
        get { self[HalfOpenKey.self] }
        set { self[HalfOpenKey.self] = newValue }
    }
}

// MARK: - Observer (apply once, high up)

extension View {
    /// Watches the device hinge on iOS 27.1+ and publishes `\.isHalfOpen` to the environment.
    /// No-op on older OS versions. Apply once at the app root so every descendant can read it.
    func observesHalfOpen() -> some View {
        modifier(HalfOpenObserverModifier())
    }
}

private struct HalfOpenObserverModifier: ViewModifier {
    @State private var isHalfOpen = false

    func body(content: Content) -> some View {
        content
            .environment(\.isHalfOpen, isHalfOpen)
            .modifier(HingeChangeIfAvailable(isHalfOpen: $isHalfOpen))
    }
}

private struct HingeChangeIfAvailable: ViewModifier {
    @Binding var isHalfOpen: Bool

    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content.onHingeChange { _, newContext in
                isHalfOpen = (newContext.hinge?.status == .partiallyOpen)
            }
        } else {
            content
        }
    }
}

// MARK: - HalfOpenSplit

/// A container that renders content differently when the device is partially open.
///
/// - Normal posture → `full` is shown.
/// - Half-open landscape → `leading` on the left half, `trailing` on the right.
/// - Half-open portrait  → `leading` on the top half, `trailing` on the bottom.
///
/// Each pane is sized to exactly one half of the screen and gets its own clipped area so
/// nothing ever straddles the hinge.
struct HalfOpenSplit<Full: View, Leading: View, Trailing: View>: View {
    @Environment(\.isHalfOpen) private var isHalfOpen
    @Environment(\.horizontalSizeClass) private var hSizeClass

    private let full: () -> Full
    private let leading: () -> Leading
    private let trailing: () -> Trailing
    /// When `true`, portrait puts `trailing` on top and `leading` on the bottom.
    /// Landscape order is unchanged (leading left, trailing right).
    private let swapInPortrait: Bool
    /// When `true`, also split in fully-open landscape on a regular-width device
    /// (iPad, iPhone Duo inner screen). Half-open still takes precedence.
    private let alwaysSplitInLandscape: Bool
    /// When `true`, also split in fully-open portrait on a regular-width device,
    /// putting `trailing` (detail) on the LEFT and `leading` (list) on the RIGHT.
    /// Half-open portrait is unaffected — the hinge forces top/bottom.
    private let alwaysSplitInPortrait: Bool
    /// Width of the leading pane as a fraction of the total in the fully-open
    /// landscape split. Half-open always splits down the middle.
    private let leadingFraction: CGFloat

    init(
        swapInPortrait: Bool = false,
        alwaysSplitInLandscape: Bool = false,
        alwaysSplitInPortrait: Bool = false,
        leadingFraction: CGFloat = 0.5,
        @ViewBuilder full: @escaping () -> Full,
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.swapInPortrait = swapInPortrait
        self.alwaysSplitInLandscape = alwaysSplitInLandscape
        self.alwaysSplitInPortrait = alwaysSplitInPortrait
        self.leadingFraction = max(0.2, min(0.8, leadingFraction))
        self.full = full
        self.leading = leading
        self.trailing = trailing
    }

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            let isRegular = hSizeClass == .regular
            let fullyOpenPortraitSplit = alwaysSplitInPortrait && isRegular && !landscape && !isHalfOpen
            let shouldSplit =
                isHalfOpen ||
                (alwaysSplitInLandscape && isRegular && landscape) ||
                fullyOpenPortraitSplit

            if shouldSplit {
                if landscape {
                    let leadWidth = isHalfOpen ? geo.size.width / 2 : geo.size.width * leadingFraction
                    HStack(spacing: 0) {
                        leading()
                            .frame(width: leadWidth, height: geo.size.height)
                            .clipped()
                        Divider()
                        trailing()
                            .frame(width: geo.size.width - leadWidth, height: geo.size.height)
                            .clipped()
                    }
                } else if fullyOpenPortraitSplit {
                    // iPad/Duo fully-open portrait: detail on LEFT, list on RIGHT.
                    let listWidth = geo.size.width * leadingFraction
                    HStack(spacing: 0) {
                        trailing()
                            .frame(width: geo.size.width - listWidth, height: geo.size.height)
                            .clipped()
                        Divider()
                        leading()
                            .frame(width: listWidth, height: geo.size.height)
                            .clipped()
                    }
                } else {
                    VStack(spacing: 0) {
                        if swapInPortrait {
                            trailing()
                                .frame(width: geo.size.width, height: geo.size.height / 2)
                                .clipped()
                            Divider()
                            leading()
                                .frame(width: geo.size.width, height: geo.size.height / 2)
                                .clipped()
                        } else {
                            leading()
                                .frame(width: geo.size.width, height: geo.size.height / 2)
                                .clipped()
                            Divider()
                            trailing()
                                .frame(width: geo.size.width, height: geo.size.height / 2)
                                .clipped()
                        }
                    }
                }
            } else {
                full()
            }
        }
    }
}
