import Foundation
import SwiftUI
import UniformTypeIdentifiers
import AppKit

struct PreviewExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.png, .image] }

    var image: NSImage
    var fileName: String
    var backgroundColor: NSColor?

    init(image: NSImage, fileName: String, backgroundColor: NSColor? = nil) {
        self.image = image
        self.fileName = fileName
        self.backgroundColor = backgroundColor
    }

    init(configuration: ReadConfiguration) throws { fatalError("Not supported") }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = Self.pngData(from: image, backgroundColor: backgroundColor)
        let wrapper = FileWrapper(regularFileWithContents: data ?? Data())
        wrapper.preferredFilename = fileName
        return wrapper
    }

    static func pngData(from image: NSImage, backgroundColor: NSColor? = nil) -> Data? {
        var imageRect = CGRect(origin: .zero, size: image.size)
        guard let cgImage = image.cgImage(forProposedRect: &imageRect, context: nil, hints: nil) else { return nil }

        let width = cgImage.width
        let height = cgImage.height
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }

        context.setFillColor((backgroundColor ?? .black).cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let out = context.makeImage() else { return nil }
        let rep = NSBitmapImageRep(cgImage: out)
        rep.size = image.size
        return rep.representation(using: .png, properties: [:])
    }
}
