import SwiftUI

struct PlayerTokenView: View {
    let player: Player
    var sourceKey: String? = nil
    var isOnCourt: Bool = true
    var isQueued: Bool = false
    var benchTokenSize: CGFloat = 40
    var secondaryColor: Color = .orange

    private var photoSize: CGFloat { isOnCourt ? 62 : benchTokenSize }

    var body: some View {
        VStack(spacing: 3) {
            PlayerPhotoView(player: player, size: photoSize)
                .overlay(
                    Circle()
                        .strokeBorder(player.genderColor, lineWidth: 3)
                )
                .overlay(
                    Circle()
                        .strokeBorder(secondaryColor, lineWidth: 1.5)
                        .padding(-2.5)
                )
                .overlay(alignment: .topTrailing) {
                    if isQueued {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 10, height: 10)
                            .overlay(Circle().strokeBorder(.white, lineWidth: 1.5))
                            .offset(x: 2, y: -2)
                    }
                }

            Text(player.name.split(separator: " ").first.map(String.init) ?? player.name)
                .font(.system(size: isOnCourt ? 13 : max(10, benchTokenSize * 0.22), weight: .semibold))
                .foregroundStyle(isOnCourt ? .white : .primary)
                .lineLimit(1)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(isOnCourt ? Color.black.opacity(0.45) : Color.clear)
                )
        }
        .draggable(DraggablePlayer(playerID: player.id, sourceKey: sourceKey))
    }
}
