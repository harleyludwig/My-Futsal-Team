import SwiftUI

struct AddGameView: View {
    let season: Season
    let viewModel: ScheduleViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var opponent: String = ""
    @State private var date: Date = nextSaturday(at: 10)
    @State private var location: String = ""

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
            .navigationTitle("Schedule Game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(!isValid)
                }
            }
        }
    }

    private func save() {
        viewModel.addScheduledGame(
            opponent: opponent,
            date: date,
            location: location,
            in: season
        )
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
