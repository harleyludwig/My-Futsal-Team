import SwiftUI

/// First-time tutorial explaining drag-and-drop + sub stacking on the Court tab.
/// Shown automatically once a coach has at least one player; re-openable from
/// the "?" button in the Court toolbar.
struct CourtTutorialView: View {
    @Binding var isPresented: Bool
    let primaryColor: Color

    @AppStorage(AppSettingKeys.courtTutorialDone) private var tutorialDone = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    VStack(spacing: 12) {
                        Image(systemName: "figure.soccer")
                            .font(.system(size: 64))
                            .foregroundStyle(primaryColor)
                        Text("How the Court Works")
                            .font(.title.bold())
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 24)

                    step(
                        number: 1,
                        icon: "hand.draw.fill",
                        title: "Drag a player onto a position",
                        body: "Grab any player from the bench at the bottom and drop them onto one of the circles on the court. That player is now in your starting lineup at that position."
                    )

                    step(
                        number: 2,
                        icon: "rectangle.stack.fill",
                        title: "Stack up to 3 players per spot",
                        body: "Drag a second or third player onto an occupied position. They line up behind the starter as subs (you'll see their names listed below). The orange dot on the bench shows a player already queued at a position."
                    )

                    step(
                        number: 3,
                        icon: "arrow.triangle.2.circlepath",
                        title: "Tap to rotate",
                        body: "Tap the active player at any position to rotate them out — the next sub takes the spot and they go to the back of the line."
                    )

                    VStack(spacing: 6) {
                        Image(systemName: "questionmark.circle")
                            .foregroundStyle(.secondary)
                        Text("You can re-open this anytime from the **?** button in the Court toolbar.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .navigationTitle("Court Tutorial")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Got It") {
                        tutorialDone = true
                        isPresented = false
                    }
                    .tint(primaryColor)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func step(number: Int, icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                Circle()
                    .fill(primaryColor.opacity(0.15))
                    .frame(width: 48, height: 48)
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(primaryColor)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(body)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
        )
    }
}
