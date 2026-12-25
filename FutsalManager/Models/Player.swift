import Foundation
import SwiftData
import SwiftUI

@Model
final class Player {
    var id: UUID = UUID()
    var name: String = ""

    /// Numeric tracking value. Interpretation depends on the season's `trackingMode`:
    /// - Grade mode: 1...12
    /// - Age mode: 4...18
    /// - BirthYear mode: e.g. 2000...2021
    var trackingValue: Int = 0

    var photoData: Data? = nil
    var isArchived: Bool = false
    var gender: String = "Boy"        // hidden in UI when season isn't co-ed
    var totalGoals: Int = 0
    var totalAssists: Int = 0
    var totalSaves: Int = 0
    var jerseyNumber: String = ""
    var parentPhone: String = ""
    var sortOrder: Int = 0

    @Relationship var season: Season? = nil

    @Relationship(deleteRule: .cascade, inverse: \FormCompletion.player)
    var formCompletions: [FormCompletion]? = nil

    init(name: String, trackingValue: Int, gender: String = "Boy", photoData: Data? = nil) {
        self.id = UUID()
        self.name = name
        self.trackingValue = trackingValue
        self.gender = gender
        self.photoData = photoData
        self.isArchived = false
        self.totalGoals = 0
        self.totalAssists = 0
        self.totalSaves = 0
        self.jerseyNumber = ""
        self.parentPhone = ""
    }

    var genderColor: Color {
        gender == "Girl" ? .pink : .blue
    }

    var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return String(letters).uppercased()
    }
}
