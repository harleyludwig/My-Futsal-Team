import Foundation
import SwiftData
import SwiftUI

@Model
final class Player {
    var id: UUID = UUID()
    var name: String = ""
    var grade: String = ""
    var photoData: Data? = nil
    var isArchived: Bool = false
    var gender: String = "Boy"
    var totalGoals: Int = 0
    var totalSaves: Int = 0
    var jerseyNumber: String = ""
    var parentPhone: String = ""
    var waiverSigned: Bool = false
    var gradeCheckStatus: String = "Pending"   // "Pending" | "Eligible" | "Ineligible"
    var season: Season? = nil

    init(name: String, grade: String, gender: String = "Boy", photoData: Data? = nil) {
        self.id = UUID()
        self.name = name
        self.grade = grade
        self.gender = gender
        self.photoData = photoData
        self.isArchived = false
        self.totalGoals = 0
        self.totalSaves = 0
        self.jerseyNumber = ""
        self.parentPhone = ""
        self.waiverSigned = false
        self.gradeCheckStatus = "Pending"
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
