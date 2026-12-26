import SwiftUI
import SwiftData

struct AddGameView: View {
    let season: Season
    let viewModel: ScheduleViewModel
    /// When non-nil, the form edits this game in place instead of creating a new one.
    var editingGame: Game? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var opponent: String = ""
    @State private var date: Date = nextSaturday(at: 10)
    @State private var location: String = ""
    @State private var didLoad = false

    private var isEditing: Bool { editingGame != nil }

    private var isValid: Bool {
        !opponent.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Game") {
                    TextField("Opponent", text: $opponent)
                        .textInputAutocapitalization(.words)
                    DatePicker("Date & Time", selection: $date)
                    TextField("Location (optional)", text: $location)
                        .textInputAutocapitalization(.words)
                }
            }
            .navigationTitle(isEditing ? "Edit Game" : "Schedule Game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Add") { save() }
                        .disabled(!isValid)
                }
            }
            .onAppear {
                guard !didLoad, let game = editingGame else { return }
                opponent = game.opponentName
                date = game.date
                location = game.location
                didLoad = true
            }
        }
    }

    private func save() {
        if let game = editingGame {
            game.opponentName = opponent
            game.date = date
            game.location = location
            try? context.save()
        } else {
            viewModel.addScheduledGame(
                opponent: opponent,
                date: date,
                location: location,
                in: season
            )
        }
        dismiss()
    }

    /// Default scheduling time = next Saturday at the given hour, local time.
    private static func nextSaturday(at hour: Int) -> Date {
        let cal = Calendar.current
        var components = DateComponents()
        components.hour = hour
        components.minute = 0
        components.weekday = 7   // Saturday in Gregorian
        return cal.nextDate(
            after: Date(),
            matching: components,
            matchingPolicy: .nextTime
        ) ?? Date()
    }
}
