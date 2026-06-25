import Foundation
import SwiftData

/// One player's status on one form. Created eagerly when either a new player
/// is added (one per existing FormTemplate) or a new FormTemplate is added
/// (one per existing player). Deleted via cascade when either side goes away.
@Model
final class FormCompletion {
    var id: UUID = UUID()
    var isSigned: Bool = false
    var signedAt: Date? = nil

    @Relationship var template: FormTemplate? = nil
    @Relationship var player: Player? = nil

    init(isSigned: Bool = false) {
        self.id = UUID()
        self.isSigned = isSigned
        self.signedAt = isSigned ? Date() : nil
    }
}
