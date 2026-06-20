import SwiftUI

/// Draws the futsal pitch background — grass color + court markings.
struct CourtFieldView: View {
    private let grass = Color(red: 0.22, green: 0.62, blue: 0.22)
    private let line  = Color.white.opacity(0.85)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                grass

                // Outer boundary
                Rectangle()
                    .stroke(line, lineWidth: 2)
                    .padding(4)

                // Halfway line
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h / 2))
                    p.addLine(to: CGPoint(x: w, y: h / 2))
                }
                .stroke(line, lineWidth: 2)

                // Center circle
                Circle()
                    .stroke(line, lineWidth: 2)
                    .frame(width: min(w, h) * 0.22, height: min(w, h) * 0.22)
                    .position(x: w / 2, y: h / 2)

                // Center dot
                Circle()
                    .fill(line)
                    .frame(width: 6, height: 6)
                    .position(x: w / 2, y: h / 2)

                // Top goal area (arc-like rectangle) — opponent
                let topGoal = CGRect(
                    x: w * 0.25, y: 4,
                    width: w * 0.5, height: h * 0.13
                )
                Path(topGoal)
                    .stroke(line, lineWidth: 2)

                // Bottom goal area — ours
                let botGoal = CGRect(
                    x: w * 0.25, y: h - 4 - h * 0.13,
                    width: w * 0.5, height: h * 0.13
                )
                Path(botGoal)
                    .stroke(line, lineWidth: 2)
            }
        }
    }
}
