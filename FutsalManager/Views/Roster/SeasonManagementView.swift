import SwiftUI

struct SeasonManagementView: View {
    let season: Season
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var newSeasonName = ""
    @State private var showConfirm = false

    private var playerCount: Int { (season.players ?? []).count }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Current Season", value: season.name)
                    LabeledContent("Players", value: "\(playerCount)")
                    LabeledContent("Started", value: season.startDate.formatted(date: .abbreviated, time: .omitted))
                }

                Section("Start New Season") {
                    TextField("New season name (e.g. Spring 2027)", text: $newSeasonName)
                }

                Section {
                    Button(role: .destructive) {
                        showConfirm = true
                    } label: {
                        Label("End Season & Start Fresh", systemImage: "arrow.clockwise")
                    }
                    .disabled(newSeasonName.trimmingCharacters(in: .whitespaces).isEmpty)
                } footer: {
                    Text("All current players will be archived. You can add them back from Archived Players.")
                }
            }
            .navigationTitle("Season")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "End \"\(season.name)\"?",
                isPresented: $showConfirm,
                titleVisibility: .visible
            ) {
                Button("End Season & Start \"\(newSeasonName)\"", role: .destructive) {
                    RosterViewModel(context: context).endSeason(season, newSeasonName: newSeasonName)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("All \(playerCount) players will be archived. This cannot be undone.")
            }
        }
    }
}
