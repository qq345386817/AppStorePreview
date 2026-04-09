//
//  ExportDocument.swift
//  AppStorePreview
//
//  Created by PK on 2025/8/11.
//

import SwiftUI
import UniformTypeIdentifiers
#if os(macOS)
typealias UIImage = NSImage
typealias UIView = NSView
#else
import UIKit
#endif

class ExportDocument: NSObject, ReferenceFileDocument {
    func snapshot(contentType: UTType) throws -> Data {
        data
    }
    
    func fileWrapper(snapshot: Data, configuration: WriteConfiguration) throws -> FileWrapper {
        let wrapper = FileWrapper(regularFileWithContents: snapshot)
        wrapper.preferredFilename = fileName
        return wrapper
    }
    
    static var readableContentTypes: [UTType] {
        [.video, .audio, .image, .png, .jpeg, .mpeg4Audio, .url, .mpeg4Movie]
    }
    
    var data: Data {
        if let image = previewImage {
            // Get CGImage from NSImage
            var imageRect = CGRect(origin: .zero, size: image.size)
            guard let cgImage = image.cgImage(forProposedRect: &imageRect, context: nil, hints: nil) else {
                return Data()
            }
            
            let width = cgImage.width
            let height = cgImage.height
            let bitsPerComponent = 8
            // Let CoreGraphics calculate optimal bytesPerRow by passing 0
            let bytesPerRow = 0 
            
            // Create a bitmap context without alpha (RGBX)
            // kCGImageAlphaNoneSkipLast ignores the alpha byte -> effectively opaque.
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            if let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: bitsPerComponent,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ) {
                // Draw opaque background (using the matched background color)
                // This ensures that any sub-pixel aliasing at the edges blends with the correct color
                // instead of showing a black or white border line.
                let fillColor = backgroundColor ?? NSColor.black
                context.setFillColor(fillColor.cgColor)
                context.fill(CGRect(x: 0, y: 0, width: width, height: height))
                
                // Draw original image
                context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
                
                if let newCGImage = context.makeImage() {
                    // Convert back to NSBitmapImageRep for PNG export
                    let bitmapRep = NSBitmapImageRep(cgImage: newCGImage)
                    bitmapRep.size = image.size // Restore point size metadata if needed
                    
                    if let png = bitmapRep.representation(using: .png, properties: [:]) {
                        return png
                    }
                }
            }
        }
        guard let url = documentUrl else { return Data() }
        do {
            return try Data(contentsOf: url)
        } catch {
            track(error)
        }
        return Data()
    }
    var documentUrl: URL?
    var previewImage: UIImage?
    var fileName: String = ""
    var language: String = ""
    var backgroundColor: NSColor?
    
    init(documentUrl: URL? = nil, previewImage: UIImage? = nil, fileName: String, language: String = "", backgroundColor: NSColor? = nil) {
        self.documentUrl = documentUrl
        self.previewImage = previewImage
        self.fileName = fileName
        self.language = language
        self.backgroundColor = backgroundColor
    }
    
    required init(configuration: ReadConfiguration) throws {}
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let result = FileWrapper(regularFileWithContents: data)
        result.preferredFilename = fileName
        return result
    }
}
