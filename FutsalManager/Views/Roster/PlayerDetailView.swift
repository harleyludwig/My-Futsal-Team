import SwiftUI

struct PlayerDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    let season: Season
    var editingPlayer: Player?

    @State private var name = ""
    @State private var grade = ""
    @State private var gender = "Boy"
    @State private var photoData: Data?
    @State private var jerseyNumber = ""
    @State private var parentPhone = ""
    @State private var waiverSigned = false
    @State private var gradeCheckStatus = "Pending"
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showLibrary = false

    private var isEditing: Bool { editingPlayer != nil }
    private var isValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }
    private let grades = (4...8).map { "Grade \($0)" }

    var body: some View {
        NavigationStack {
            Form {
                Section("Photo") {
                    HStack {
                        Spacer()
                        Button { showPhotoOptions = true } label: { photoPreview }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("Player Info") {
                    TextField("Full Name", text: $name)
                        .textContentType(.name)

                    HStack {
                        Text("#")
                            .foregroundStyle(.secondary)
                        TextField("Jersey Number", text: $jerseyNumber)
                            .keyboardType(.numberPad)
                    }

                    Picker("Grade", selection: $grade) {
                        Text("Select grade").tag("")
                        ForEach(grades, id: \.self) { g in
                            Text(g).tag(g)
                        }
                    }

                    Picker("Gender", selection: $gender) {
                        Text("Boy").tag("Boy")
                        Text("Girl").tag("Girl")
                    }
                    .pickerStyle(.segmented)
                }

                Section("Parent Contact") {
                    HStack {
                        Image(systemName: "phone.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 20)
                        TextField("Parent Phone Number", text: $parentPhone)
                            .textContentType(.telephoneNumber)
                            .keyboardType(.phonePad)
                    }
                }

                Section("Forms") {
                    Toggle(isOn: $waiverSigned) {
                        Label("Parent Waiver Signed", systemImage: waiverSigned ? "checkmark.seal.fill" : "checkmark.seal")
                            .foregroundStyle(waiverSigned ? .green : .primary)
                    }
                    .tint(.green)

                    Picker("Grade Check", selection: $gradeCheckStatus) {
                        Label("Pending", systemImage: "clock").tag("Pending")
                        Label("Eligible", systemImage: "checkmark.circle.fill").tag("Eligible")
                        Label("Ineligible", systemImage: "xmark.circle.fill").tag("Ineligible")
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Player" : "Add Player")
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
            .onAppear { populate() }
            .confirmationDialog("Add Photo", isPresented: $showPhotoOptions) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button("Take Photo") { showCamera = true }
                }
                Button("Choose from Library") { showLibrary = true }
                if photoData != nil {
                    Button("Remove Photo", role: .destructive) { photoData = nil }
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { data in photoData = data }
                    .ignoresSafeArea()
            }
            .sheet(isPresented: $showLibrary) {
                LibraryPicker { data in photoData = data }
                    .ignoresSafeArea()
            }
        }
    }

    @ViewBuilder
    private var photoPreview: some View {
        let color = gender == "Girl" ? Color.pink : Color.blue
        if let data = photoData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 80, height: 80)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(color, lineWidth: 3))
        } else {
            Circle()
                .fill(color.opacity(0.1))
                .frame(width: 80, height: 80)
                .overlay {
                    Image(systemName: "camera.fill")
                        .font(.title2)
                        .foregroundStyle(color)
                }
        }
    }

    private func populate() {
        guard let player = editingPlayer else { return }
        name = player.name
        grade = player.grade
        gender = player.gender
        photoData = player.photoData
        jerseyNumber = player.jerseyNumber
        parentPhone = player.parentPhone
        waiverSigned = player.waiverSigned
        gradeCheckStatus = player.gradeCheckStatus
    }

    private func save() {
        if let player = editingPlayer {
            player.name = name
            player.grade = grade
            player.gender = gender
            player.photoData = photoData
            player.jerseyNumber = jerseyNumber
            player.parentPhone = parentPhone
            player.waiverSigned = waiverSigned
            player.gradeCheckStatus = gradeCheckStatus
        } else {
            let vm = RosterViewModel(context: context)
            vm.addPlayer(
                name: name, grade: grade, gender: gender, photoData: photoData,
                jerseyNumber: jerseyNumber, parentPhone: parentPhone,
                waiverSigned: waiverSigned, gradeCheckStatus: gradeCheckStatus,
                to: season
            )
        }
        dismiss()
    }
}
