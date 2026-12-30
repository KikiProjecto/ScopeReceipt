import AVFoundation
import Foundation
import ImageIO
import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor
struct CameraPicker: UIViewControllerRepresentable {
    let completion: (Result<URL, Error>) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }

    func makeUIViewController(context: Context) -> HostController {
        let controller = HostController()
        controller.coordinator = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: HostController, context: Context) {
        context.coordinator.completion = completion
    }

    static func dismantleUIViewController(_ controller: HostController, coordinator: Coordinator) {
        coordinator.finish(.failure(MediaImportError.cancelled))
        controller.dismiss(animated: false)
    }

    static func generatedImportedSource(from image: UIImage) throws -> URL {
        guard image.images == nil, let pixels = image.cgImage else { throw MediaImportError.cameraImageUnavailable }
        try MediaLimits.validateDimensions(width: pixels.width, height: pixels.height)
        let orientation: UInt32
        switch image.imageOrientation {
        case .up: orientation = 1
        case .upMirrored: orientation = 2
        case .down: orientation = 3
        case .downMirrored: orientation = 4
        case .leftMirrored: orientation = 5
        case .right: orientation = 6
        case .rightMirrored: orientation = 7
        case .left: orientation = 8
        @unknown default: throw MediaImportError.invalidImage
        }
        // UIImagePickerController usually supplies pixels, not a camera-original file URL.
        // Encode directly to disk; jpegData would allocate another entire compressed image.
        return try MediaFileIO.withStagingDirectory(in: FileManager.default.temporaryDirectory) { directory in
            let staged = directory.appendingPathComponent(UUID().uuidString)
            try ImageProcessor.writeJPEG(pixels, orientation: orientation, to: staged)
            return try MediaFileIO.publishTemporary(staged, extension: "jpg")
        }
    }

    @MainActor
    final class HostController: UIViewController {
        weak var coordinator: Coordinator?
        private var started = false

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .systemBackground
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard !started else { return }
            started = true
            coordinator?.start(in: self)
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var completion: (Result<URL, Error>) -> Void
        private var completed = false
        private var authorizationTask: Task<Void, Never>?

        init(completion: @escaping (Result<URL, Error>) -> Void) {
            self.completion = completion
        }

        func start(in presenter: UIViewController) {
            guard !completed, authorizationTask == nil else { return }
            guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                finish(.failure(MediaImportError.cameraUnavailable))
                return
            }
            // Missing usage text causes an OS exception, not a recoverable authorization error.
            guard let reason = Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String,
                  !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                finish(.failure(MediaImportError.cameraConfigurationMissing))
                return
            }
            authorizationTask = Task { @MainActor [weak self, weak presenter] in
                let authorized: Bool
                switch AVCaptureDevice.authorizationStatus(for: .video) {
                case .authorized: authorized = true
                case .notDetermined: authorized = await AVCaptureDevice.requestAccess(for: .video)
                case .denied, .restricted: authorized = false
                @unknown default: authorized = false
                }
                guard let self, !self.completed, !Task.isCancelled else { return }
                guard authorized else {
                    self.finish(.failure(MediaImportError.cameraAccessDenied))
                    return
                }
                guard let presenter, presenter.viewIfLoaded?.window != nil else {
                    self.finish(.failure(MediaImportError.cancelled))
                    return
                }
                guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                    self.finish(.failure(MediaImportError.cameraUnavailable))
                    return
                }
                let picker = UIImagePickerController()
                picker.sourceType = .camera
                picker.mediaTypes = [UTType.image.identifier]
                picker.cameraCaptureMode = .photo
                picker.allowsEditing = false
                picker.modalPresentationStyle = .fullScreen
                picker.delegate = self
                presenter.present(picker, animated: true)
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            finish(.failure(MediaImportError.cancelled), picker: picker)
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            guard !completed else { return }
            do {
                guard info[.mediaType] as? String == UTType.image.identifier,
                      info[.livePhoto] == nil else { throw MediaImportError.unsupportedImage }
                let source: URL
                if let providedURL = info[.imageURL] as? URL {
                    source = try ImportedPhotoFile.importing(source: providedURL).url
                } else if let image = info[.originalImage] as? UIImage {
                    source = try CameraPicker.generatedImportedSource(from: image)
                } else {
                    throw MediaImportError.cameraImageUnavailable
                }
                finish(.success(source), picker: picker)
            } catch {
                finish(.failure(error), picker: picker)
            }
        }

        func finish(_ result: Result<URL, Error>, picker: UIImagePickerController? = nil) {
            guard !completed else { return }
            completed = true
            authorizationTask?.cancel()
            authorizationTask = nil
            picker?.dismiss(animated: true)
            completion(result)
        }
    }
}
