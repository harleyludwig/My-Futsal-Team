import SwiftUI
import UIKit

struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (Data) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onImage: onImage) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.allowsEditing = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onImage: (Data) -> Void

        init(onImage: @escaping (Data) -> Void) {
            self.onImage = onImage
        }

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

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            picker.dismiss(animated: true)
            let image = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage)
            guard let image, let data = Self.compress(image) else { return }
            onImage(data)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
