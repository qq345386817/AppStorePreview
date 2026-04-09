//
//  PreviewEngine.swift
//  AppStorePreview
//
//  Created by PK on 2026/4/9.
//

import SwiftUI
import AppKit

import AppKit

enum BezelType {
    case i14
    case pm15   // iPhone 15 Pro Max
    case pm16
    case iPadL
    case iPadP
    
    var fileName: String {
        switch self {
        case .i14: return "iPhone 14 - Starlight - Portrait"
        case .pm15: return "15pm-Portrait"
        case .pm16: return "iPhone 16 Pro Max - Black Titanium - Portrait"
        case .iPadL: return "iPad Air 13\" - M2 - Stardust - Landscape"
        case .iPadP: return "iPad Air 13\" - M2 - Stardust - Portrait"
        }
    }
    
    var shortName: String {
        switch self {
        case .i14: return "14"
        case .pm15: return "15pm"
        case .pm16: return "16pm"
        case .iPadL: return "iPadL"
        case .iPadP: return "iPadP"
        }
    }
    
    var topMargin: CGFloat {
        switch self {
        case .pm15: return 100
        case .pm16: return 0
        default: return 0
        }
    }
    var textPaddingV: CGFloat {
        switch self {
        case .pm15: return 80
        case .pm16: return 60
        default: return 0
        }
    }
    var imageOffsetY: CGFloat {
        switch self {
        case .pm15: return -12
        case .pm16: return -20
        default: return 0
        }
    }
}

struct PreviewInput {

    var image: NSImage
    var text: String
    var backgroundColor: Color
    var bezelType: BezelType
    var destSize: CGSize = CGSize(width: 1320, height: 2868) // Default for 16pm
}

class PreviewEngine {
    let resourceProvider: ResourceProvider
    
    init(resourceProvider: ResourceProvider = BundleResourceProvider()) {
        self.resourceProvider = resourceProvider
    }
    
    @MainActor
    func render(input: PreviewInput) -> NSImage? {
        // 1. Load Bezel
        guard let bezelImg = resourceProvider.loadBezel(type: input.bezelType) else {
            print("Failed to load bezel: \(input.bezelType)")
            return nil
        }
        
        // 2. Composite Bezel and Screenshot
        let bezelScale = bezelImg.scale
        let bezelSize = CGSize(width: bezelImg.size.width * bezelScale, height: bezelImg.size.height * bezelScale)
        
        let compositeContent = ZStack(alignment: .center) {
            Image(nsImage: input.image)
                .frame(width: input.image.size.width, height: input.image.size.height)
                .cornerRadius(80)
            
            Image(nsImage: bezelImg)
                .frame(width: bezelSize.width, height: bezelSize.height)
                .scaleEffect(bezelScale)
        }
        .padding(0)
        .frame(width: bezelSize.width, height: bezelSize.height)
        
        let renderer = ImageRenderer(content: compositeContent)
        // Use backing scale factor if possible, otherwise default to 1.0 (or 2.0/3.0 for high res)
        #if os(macOS)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2.0
        #else
        renderer.scale = 3.0
        #endif
        
        guard let bezeledImage = renderer.nsImage else { return nil }
        
        // 3. Final Render with Text and Background
        let finalContent = VStack(alignment: .center) {
            Text(input.text)
                .foregroundColor(.white) // Default text color, can be adjusted
                .font(.system(size: 90, weight: .medium))
                .minimumScaleFactor(0.4)
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .layoutPriority(1)
                .padding(.vertical, input.bezelType.textPaddingV)
                .padding(.horizontal, 60)
            
            Spacer()
            
            Image(nsImage: bezeledImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: input.destSize.width - 20)
        }
        .background(input.backgroundColor.gradient)
        .frame(width: input.destSize.width, height: input.destSize.height)
        
        let finalRenderer = ImageRenderer(content: finalContent)
        return finalRenderer.nsImage
    }
    
    // Logic from ExportDocument to get PNG Data with proper blending
    static func pngData(from image: NSImage, backgroundColor: NSColor?) -> Data? {
        var imageRect = CGRect(origin: .zero, size: image.size)
        guard let cgImage = image.cgImage(forProposedRect: &imageRect, context: nil, hints: nil) else {
            return nil
        }
        
        let width = cgImage.width
        let height = cgImage.height
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        
        let fillColor = backgroundColor ?? NSColor.black
        context.setFillColor(fillColor.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        if let newCGImage = context.makeImage() {
            let bitmapRep = NSBitmapImageRep(cgImage: newCGImage)
            bitmapRep.size = image.size
            return bitmapRep.representation(using: .png, properties: [:])
        }
        return nil
    }
}
