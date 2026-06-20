import SwiftUI
import PhotosUI

/// PHPickerViewController wrapped for sheet presentation.
/// Returns a compressed 200x200 square JPEG (quality 0.7) to keep photos
/// small enough to sync inline via CloudKit.
struct LibraryPicker: UIViewControllerRepresentable {
    var onImage: (Data) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onImage: onImage) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onImage: (Data) -> Void
        init(onImage: @escaping (Data) -> Void) { self.onImage = onImage }

        static func compress(_ image: UIImage) -> Data? {
            let size = CGSize(width: 200, height: 200)
            let renderer = UIGraphicsImageRenderer(size: size)
            let square = renderer.image { _ in
                let aspect = image.size.width / image.size.height
                let drawRect: CGRect
                if aspect > 1 {
                    let w = size.height * aspect
                    drawRect = CGRect(x: -(w - size.width) / 2, y: 0, width: w, height: size.height)
                } else {
                    let h = size.width / aspect
                    drawRect = CGRect(x: 0, y: -(h - size.height) / 2, width: size.width, height: h)
                }
                image.draw(in: drawRect)
            }
            return square.jpegData(compressionQuality: 0.7)
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider else { return }
            provider.loadDataRepresentation(forTypeIdentifier: "public.image") { data, _ in
                guard let data, let image = UIImage(data: data) else { return }
                DispatchQueue.main.async {
                    if let compressed = Self.compress(image) {
                        self.onImage(compressed)
                    }
                }
            }
        }
    }
}
