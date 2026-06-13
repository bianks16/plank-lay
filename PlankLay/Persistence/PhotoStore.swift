import UIKit

/// Saves/loads JPEGs to the Documents/Photos folder, keyed by a string id.
/// Keeps a small in-memory cache so list scrolling stays smooth.
final class PhotoStore {
    static let shared = PhotoStore()

    private let cache = NSCache<NSString, UIImage>()

    private var folder: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Photos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private func url(for id: String) -> URL {
        folder.appendingPathComponent("\(id).jpg")
    }

    /// Saves an image (downscaled) and returns its id.
    @discardableResult
    func save(_ image: UIImage) -> String {
        let id = UUID().uuidString
        let scaled = downscale(image, maxDimension: 1400)
        if let data = scaled.jpegData(compressionQuality: 0.8) {
            try? data.write(to: url(for: id), options: [.atomic])
            cache.setObject(scaled, forKey: id as NSString)
        }
        return id
    }

    func load(_ id: String) -> UIImage? {
        if let cached = cache.object(forKey: id as NSString) { return cached }
        guard let data = try? Data(contentsOf: url(for: id)),
              let img = UIImage(data: data) else { return nil }
        cache.setObject(img, forKey: id as NSString)
        return img
    }

    func delete(_ id: String) {
        cache.removeObject(forKey: id as NSString)
        try? FileManager.default.removeItem(at: url(for: id))
    }

    private func downscale(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let largest = max(size.width, size.height)
        guard largest > maxDimension else { return image }
        let scale = maxDimension / largest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}
