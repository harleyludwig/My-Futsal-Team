import SwiftUI

/// Renders a player's photo as a circular avatar, falling back to a
/// solid color disc with their initials when no photo is set.
struct PlayerPhotoView: View {
    let player: Player
    let size: CGFloat

    var body: some View {
        Group {
            if let data = player.photoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    player.genderColor.opacity(0.85)
                    Text(player.initials)
                        .font(.system(size: size * 0.36, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}
