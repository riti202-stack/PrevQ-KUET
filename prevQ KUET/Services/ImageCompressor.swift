import UIKit

enum AppError: LocalizedError {
    case invalidImage
    case imageTooLarge

    var errorDescription: String? {
        switch self {
        case .invalidImage: return "The selected file is not a valid image."
        case .imageTooLarge: return "The image is too large. Please try another photo."
        }
    }
}

/// Firestore documents are limited to 1 MiB and Base64 adds ~33%,
/// so the JPEG is kept under ~700 KB before it is stored.
enum ImageCompressor {
    static func compressForFirestore(_ data: Data, maxBytes: Int = 700_000) throws -> Data {
        guard let original = UIImage(data: data) else { throw AppError.invalidImage }

        for dimension in [1600, 1200, 900] as [CGFloat] {
            let resized = original.resized(maxDimension: dimension)
            for quality in stride(from: 0.7, through: 0.25, by: -0.15) {
                if let jpeg = resized.jpegData(compressionQuality: quality), jpeg.count <= maxBytes {
                    return jpeg
                }
            }
        }
        throw AppError.imageTooLarge
    }
}

extension UIImage {
    func resized(maxDimension: CGFloat) -> UIImage {
        let longestSide = max(size.width, size.height)
        guard longestSide > maxDimension else { return self }

        let scale = maxDimension / longestSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
