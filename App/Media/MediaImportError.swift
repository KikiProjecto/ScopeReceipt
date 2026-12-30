import Foundation

enum MediaImportError: Error, LocalizedError, Equatable {
    case invalidFile
    case sourceTooLarge
    case sourceChanged
    case pixelLimitExceeded
    case unsupportedImage
    case invalidImage
    case destinationExists
    case encodingFailed
    case cameraUnavailable
    case cameraAccessDenied
    case cameraImageUnavailable
    case cameraConfigurationMissing
    case cancelled

    var errorDescription: String? {
        switch self {
        case .invalidFile: String(localized: "Choose a readable local image file.")
        case .sourceTooLarge: String(localized: "This photo exceeds the 20 MiB file limit. Choose a smaller photo.")
        case .sourceChanged: String(localized: "The photo changed while importing. Try selecting it again.")
        case .pixelLimitExceeded: String(localized: "This photo exceeds the 40 megapixel limit. Choose a smaller photo.")
        case .unsupportedImage: String(localized: "Choose a still JPEG, PNG, or HEIC photo. Animated images, RAW files, and videos aren’t supported.")
        case .invalidImage: String(localized: "This photo is empty, damaged, or can’t be decoded.")
        case .destinationExists: String(localized: "An image already exists at this destination. Nothing was replaced.")
        case .encodingFailed: String(localized: "The photo couldn’t be prepared. Check available storage and try again.")
        case .cameraUnavailable: String(localized: "A camera isn’t available on this device. Choose a photo instead.")
        case .cameraAccessDenied: String(localized: "Camera access isn’t allowed. You can change access in Settings or choose a photo instead.")
        case .cameraImageUnavailable: String(localized: "The camera didn’t return a usable still photo. Try again.")
        case .cameraConfigurationMissing: String(localized: "Camera access isn’t configured for this app. Choose a photo instead.")
        case .cancelled: String(localized: "Photo capture was cancelled. No photo was imported.")
        }
    }
}
