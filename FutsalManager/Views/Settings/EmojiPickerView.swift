import SwiftUI
import SwiftData

/// Curated emoji picker for coaches who don't have a digital logo file.
/// Tapping an emoji sets `season.imageMode = "emoji"` + `season.emojiSymbol`,
/// then dismisses.
struct EmojiPickerView: View {
    let season: Season
    @Binding var isPresented: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var context

    private var primary: Color { season.primaryColorAdjusted(for: colorScheme) }

    private let emojiSets: [(name: String, emojis: [String])] = [
        ("Sports", [
            "⚽", "🏀", "🏈", "⚾", "🥎", "🎾", "🏐", "🏉", "🥏", "🏒",
            "🏑", "🥍", "🏓", "🏸", "🥊", "🥋", "🥅", "⛳", "🏹", "🎣",
        ]),
        ("Trophies & Awards", [
            "🏆", "🥇", "🥈", "🥉", "🎖️", "🏅", "👑", "💎", "⭐", "🌟",
        ]),
        ("Predators", [
            "🦁", "🐯", "🐻", "🐺", "🦊", "🦅", "🦉", "🐍", "🦈", "🐊",
            "🦂", "🕷️", "🐅", "🐆",
        ]),
        ("Strong & Mighty", [
            "🐂", "🐃", "🐎", "🐗", "🦏", "🦛", "🐘", "🦌", "🐏", "🐐",
            "🦬", "🐫", "🦙",
        ]),
        ("Mythical & Fierce", [
            "🐉", "🐲", "🦖", "🦕", "👹", "👺", "💀", "☠️", "🔥", "⚡",
        ]),
        ("Sky & Sea", [
            "🦇", "🦋", "🐝", "🦜", "🦃", "🐓", "🐙", "🦑", "🦀", "🐢",
            "🐬", "🐳", "🐋", "🐧",
        ]),
        ("Battle", [
            "⚔️", "🛡️", "🏴‍☠️", "💪", "🦾", "🚀", "🎯", "♠️", "♣️", "♥️",
        ]),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    ForEach(emojiSets, id: \.name) { set in
                        Section {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 12) {
                                ForEach(set.emojis, id: \.self) { emoji in
                                    Button {
                                        pick(emoji)
                                    } label: {
                                        Text(emoji)
                                            .font(.system(size: 36))
                                            .frame(width: 50, height: 50)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(emoji == season.emojiSymbol
                                                          ? primary.opacity(0.2)
                                                          : Color(.systemBackground))
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .strokeBorder(
                                                        emoji == season.emojiSymbol ? primary : .clear,
                                                        lineWidth: 2
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        } header: {
                            Text(set.name)
                                .font(.headline)
                                .padding(.horizontal, 4)
                        }
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Choose Emoji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
            }
        }
    }

    private func pick(_ emoji: String) {
        season.emojiSymbol = emoji
        season.imageMode = "emoji"
        try? context.save()
        isPresented = false
    }
}
