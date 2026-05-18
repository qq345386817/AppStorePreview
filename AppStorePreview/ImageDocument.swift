import SwiftUI
import AppKit
import Foundation
import UniformTypeIdentifiers

struct ImageDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.image, .png, .jpeg] }

    var image: NSImage = NSImage()
    var fileName: String = ""

    init(image: NSImage, name: String) {
        self.image = image
        self.fileName = name
    }

    init(configuration: ReadConfiguration) throws {}

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let result = FileWrapper(regularFileWithContents: image.png ?? Data())
        result.preferredFilename = fileName
        return result
    }
}

extension ImageDocument: Hashable {}

extension NSBitmapImageRep {
    var png: Data? { representation(using: .png, properties: [:]) }
}

extension Data {
    var bitmap: NSBitmapImageRep? { NSBitmapImageRep(data: self) }
}

extension NSImage {
    var png: Data? { tiffRepresentation?.bitmap?.png }

    var scale: CGFloat {
        let representation = representations.max(by: { $0.pixelsWide * $0.pixelsHigh < $1.pixelsWide * $1.pixelsHigh })
        guard let rep = representation else { return 1.0 }
        return CGFloat(rep.pixelsWide) / size.width
    }

    var cgImage: CGImage? {
        var imageRect = CGRect(x: 0, y: 0, width: size.width, height: size.height)
        return cgImage(forProposedRect: &imageRect, context: nil, hints: nil)
    }
}

extension ImageRenderer {
    @MainActor
    func nsImage(backgroundColor: NSColor = .white) -> NSImage? {
        guard let cgImage = cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.setFillColor(backgroundColor.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let newCGImage = context.makeImage() else { return nil }
        return NSImage(cgImage: newCGImage, size: NSSize(width: width, height: height))
    }
}
