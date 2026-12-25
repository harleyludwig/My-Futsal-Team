import SwiftUI

extension View {
    /// Minimizes the tab bar as the user scrolls down on iOS 26+.
    /// No-op on earlier iOS versions.
    @ViewBuilder
    func minimizingTabBar() -> some View {
        if #available(iOS 26.0, *) {
            self.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            self
        }
    }
}
