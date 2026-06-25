import Foundation
import SwiftData

/// A coach-defined form that needs to be tracked per player (e.g. "Parent Waiver",
/// "Medical Release", "Photo Authorization"). Each form has a corresponding
/// `FormCompletion` record per player tracking whether that player has it signed.
@Model
final class FormTemplate {
    var id: UUID = UUID()
    var name: String = ""
    var sortOrder: Int = 0

    @Relationship var season: Season? = nil

    @Relationship(deleteRule: .cascade, inverse: \FormCompletion.template)
    var completions: [FormCompletion]? = nil

    init(name: String, sortOrder: Int) {
        self.id = UUID()
        self.name = name
        self.sortOrder = sortOrder
    }
}
