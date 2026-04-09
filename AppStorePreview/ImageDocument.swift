//
//  ActivityView.swift
//  AppStorePreview
//
//  Created by PK on 2024/6/17.
//

import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ImageDocument: FileDocument {
    static var readableContentTypes: [UTType] {
        [.image, .png, .jpeg]
    }
    
    var data: Data {
        if let data = image.png {
            return data
        }
        return Data()
    }
    var image: NSImage = NSImage()
    var fileName: String = ""
    
    init(image: NSImage, name: String) {
        self.image = image
        self.fileName = name
    }
    
    init(configuration: ReadConfiguration) throws {
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let result = FileWrapper(regularFileWithContents: data)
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
        // Find the representation with the highest pixel density
        let representation = self.representations.max(by: {
            $0.pixelsWide * $0.pixelsHigh < $1.pixelsWide * $1.pixelsHigh
        })
        
        guard let rep = representation else {
            return 1.0
        }
        
        return CGFloat(rep.pixelsWide) / self.size.width
    }
    
    var cgImage: CGImage? {
        var imageRect = CGRect(x: 0, y: 0, width: self.size.width, height: self.size.height)
        let cgImage = self.cgImage(forProposedRect: &imageRect, context: nil, hints: nil)
        return cgImage
    }
}

extension ImageRenderer {
    @MainActor
    func nsImage(backgroundColor: NSColor = .white) -> NSImage? {
        guard let cgImage = cgImage else { return nil }
        
        // Create a new bitmap context with no alpha
        let width = cgImage.width
        let height = cgImage.height
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            return nil
        }
        
        // Fill with background color
        context.setFillColor(backgroundColor.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        
        // Draw the image
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        // Create a new CGImage from the context
        guard let newCGImage = context.makeImage() else {
            return nil
        }
        
        // Create NSImage
        let nsImage = NSImage(cgImage: newCGImage, size: NSSize(width: width, height: height))
        return nsImage
    }
}
