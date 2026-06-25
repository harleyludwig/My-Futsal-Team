import SwiftUI

struct FormationPickerView: View {
    let season: Season
    let viewModel: CourtViewModel
    @Binding var isPresented: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            List(Formation.all) { formation in
                Button {
                    viewModel.changeFormation(to: formation, in: season)
                    isPresented = false
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(formation.name)
                                .font(.headline)
                            Text(formation.positions.map { $0.label }.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if season.selectedFormation == formation.name {
                            Image(systemName: "checkmark")
                                .foregroundStyle(season.primaryColorAdjusted(for: colorScheme))
                        }
                    }
                }
                .tint(.primary)
            }
            .navigationTitle("Choose Formation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
