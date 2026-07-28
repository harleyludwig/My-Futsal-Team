import Foundation
import SwiftData
import SwiftUI

/// Interoperability with the TryoutDay app.
///
/// Both apps read and write the same JSON schema so a roster can flow
/// TryoutDay → My Futsal Team at the start of a season, and My Futsal
/// Team → TryoutDay at the end of a season (bringing this year's players
/// back into TryoutDay as "returning" players for next year's tryouts).
///
/// The schema is intentionally identical to `TeamExporter.swift` in
/// TryoutDay: any field name or type change here must also change there.
enum TeamPortableFormat {
    /// One player row inside the export file.
    struct ExportedPlayer: Codable {
        let firstName: String
        let lastName: String
        /// Grade as an integer 4/5/6 when known (TryoutDay's Grade enum).
        /// My Futsal Team populates this from `Player.trackingValue` when
        /// the season is in Grade mode, or nil otherwise.
        let grade: Int?
        /// TryoutDay uses this for teacher; My Futsal Team has no teacher
        /// field so exports as empty string and ignores on import.
        let teacher: String
        /// TryoutDay's assigned tryout number. My Futsal Team maps this
        /// to/from `Player.jerseyNumber` (parsed as Int).
        let tryoutNumber: Int
        /// "Boy" | "Girl" | nil
        let gender: String?
        /// TryoutDay-specific: "1", "1+", "2-", "2", "2+", "3-", "3".
        /// My Futsal Team doesn't rank players so this is nil on export
        /// and ignored on import.
        let rank: String?
        /// TryoutDay-specific goalie flag. My Futsal Team doesn't have a
        /// per-player goalie flag (goalie is tracked per game via
        /// GoalieAppearance), so this is false on export and ignored on
        /// import.
        let isGoalie: Bool
        /// Base64-encoded JPEG bytes. Both apps store compressed 200x200
        /// JPEGs inline; no size adjustment needed on either side.
        let photoJPEGBase64: String?
    }

    /// The full file payload. `source` identifies which app produced the file.
    struct ExportFile: Codable {
        let source: String
        let exportedAt: Date
        let players: [ExportedPlayer]
    }

    static let filename = "Futsal Team Export.json"
    static let sourceIdentifier = "MyFutsalTeam"
}

// MARK: - Export

enum TeamExporter {
    /// Write the given season's active roster to a temp file and return the URL.
    /// Only non-archived players are exported.
    static func writeExport(for season: Season) throws -> URL {
        let players = (season.players ?? [])
            .filter { !$0.isArchived }
            .sorted { $0.name < $1.name }

        let exported = players.map { export($0, season: season) }
        let file = TeamPortableFormat.ExportFile(
            source: TeamPortableFormat.sourceIdentifier,
            exportedAt: Date(),
            players: exported
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(file)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(TeamPortableFormat.filename)
        try data.write(to: url, options: .atomic)
        return url
    }

    private static func export(_ player: Player, season: Season) -> TeamPortableFormat.ExportedPlayer {
        // Split "First Last" back into components. If only one word, put it
        // all in firstName so TryoutDay's importer keeps the record.
        let parts = player.name.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
        let first = parts.first.map(String.init) ?? player.name
        let last  = parts.count > 1 ? String(parts[1]) : ""

        // Only surface `grade` when the season is in Grade mode — otherwise
        // TryoutDay would misinterpret Age or BirthYear as a grade.
        let gradeInt: Int? = season.trackingMode == "Grade" ? player.trackingValue : nil

        // Jersey number → Int if parseable, else fallback so TryoutDay always
        // has *some* number (it uses this as the tryoutNumber for printing).
        let number = Int(player.jerseyNumber) ?? 0

        return TeamPortableFormat.ExportedPlayer(
            firstName: first,
            lastName: last,
            grade: gradeInt,
            teacher: "",             // MFT has no teacher field
            tryoutNumber: number,
            gender: player.gender,
            rank: nil,               // MFT doesn't rank
            isGoalie: false,         // MFT tracks goalie per game, not per player
            photoJPEGBase64: player.photoData?.base64EncodedString()
        )
    }
}

// MARK: - Import

@MainActor
enum TeamImporter {
    struct Summary {
        var imported = 0
        var duplicates = 0
        var invalid = 0

        var message: String {
            var parts = ["Imported \(imported) player\(imported == 1 ? "" : "s")."]
            if duplicates > 0 { parts.append("Skipped \(duplicates) already on your roster.") }
            if invalid > 0 { parts.append("Skipped \(invalid) with missing data.") }
            return parts.joined(separator: " ")
        }
    }

    /// Import a roster JSON into the given season. Accepts either the wrapped
    /// `ExportFile` format or a bare array of `ExportedPlayer` (which some
    /// hand-written files or older TryoutDay builds may produce).
    ///
    /// - Duplicates (by case-insensitive full name) are skipped.
    /// - Jersey numbers from the file are kept unless already in use on the roster.
    /// - `grade` (Int) is mapped to `Player.trackingValue`; if the current season
    ///   uses Age or BirthYear tracking, the imported grade lands in trackingValue
    ///   as-is and the coach can edit each player if the number needs shifting.
    /// - Fields My Futsal Team doesn't use (teacher, rank, isGoalie) are ignored.
    static func importPlayers(from url: URL,
                              into season: Season,
                              context: ModelContext) throws -> Summary {
        let needsScope = url.startAccessingSecurityScopedResource()
        defer { if needsScope { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let players: [TeamPortableFormat.ExportedPlayer]
        if let file = try? decoder.decode(TeamPortableFormat.ExportFile.self, from: data) {
            players = file.players
        } else {
            players = try decoder.decode([TeamPortableFormat.ExportedPlayer].self, from: data)
        }

        let vm = RosterViewModel(context: context)
        let existing = (season.players ?? []).filter { !$0.isArchived }
        var existingNames = Set(existing.map { $0.name.lowercased() })
        var usedJerseys = Set(existing.compactMap { Int($0.jerseyNumber) })

        var summary = Summary()

        for entry in players {
            let first = entry.firstName.trimmingCharacters(in: .whitespaces)
            let last = entry.lastName.trimmingCharacters(in: .whitespaces)
            let fullName = [first, last]
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            guard !fullName.isEmpty else {
                summary.invalid += 1
                continue
            }
            if existingNames.contains(fullName.lowercased()) {
                summary.duplicates += 1
                continue
            }

            // Jersey: keep imported number if free; otherwise, next-highest + 1
            // to avoid collisions across the roster.
            let jerseyString: String
            if entry.tryoutNumber > 0, !usedJerseys.contains(entry.tryoutNumber) {
                jerseyString = String(entry.tryoutNumber)
                usedJerseys.insert(entry.tryoutNumber)
            } else if entry.tryoutNumber > 0 {
                let next = (usedJerseys.max() ?? 0) + 1
                jerseyString = String(next)
                usedJerseys.insert(next)
            } else {
                jerseyString = ""
            }

            // Tracking value: use imported grade if provided, else clamp to
            // the season's default so the Picker isn't blank.
            let trackingValue: Int
            if let g = entry.grade, season.trackingBounds.contains(g) {
                trackingValue = g
            } else {
                trackingValue = season.defaultTrackingValue
            }

            // Gender: honor imported value if co-ed; otherwise pin to team type.
            let gender: String
            switch season.teamType {
            case "Boys":  gender = "Boy"
            case "Girls": gender = "Girl"
            default:      gender = entry.gender ?? "Boy"
            }

            let photoData = entry.photoJPEGBase64.flatMap { Data(base64Encoded: $0) }

            vm.addPlayer(
                name: fullName,
                trackingValue: trackingValue,
                gender: gender,
                photoData: photoData,
                jerseyNumber: jerseyString,
                parentPhone: "",
                to: season
            )
            existingNames.insert(fullName.lowercased())
            summary.imported += 1
        }

        try? context.save()
        return summary
    }
}

// MARK: - Share-sheet wrapper

/// Thin UIActivityViewController wrapper used by SettingsView to hand the
/// exported file to Files / AirDrop / Mail / etc.
struct ExportShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
