import Foundation
import CoreTransferable
import UniformTypeIdentifiers

/// Lightweight, Codable payload used by SwiftUI drag-and-drop on the court.
/// `sourceKey` distinguishes drags from the bench (`nil`) vs from a court slot.
struct DraggablePlayer: Codable, Transferable {
    let playerID: UUID
    let sourceKey: String?

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .draggablePlayer)
    }
}

extension UTType {
    static let draggablePlayer = UTType(exportedAs: "com.futsalmanager.draggableplayer")
}
