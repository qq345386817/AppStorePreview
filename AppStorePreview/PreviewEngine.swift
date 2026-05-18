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
    case macWindow

    var fileName: String {
        switch self {
        case .i14: return "iPhone 14 - Starlight - Portrait"
        case .pm15: return "15pm-Portrait"
        case .pm16: return "iPhone 16 Pro Max - Black Titanium - Portrait"
        case .iPadL: return "iPad Air 13\" - M2 - Stardust - Landscape"
        case .iPadP: return "iPad Air 13\" - M2 - Stardust - Portrait"
        case .macWindow: return ""
        }
    }

    var shortName: String {
        switch self {
        case .i14: return "14"
        case .pm15: return "15pm"
        case .pm16: return "16pm"
        case .iPadL: return "iPadL"
        case .iPadP: return "iPadP"
        case .macWindow: return "mac"
        }
    }

    var topMargin: CGFloat {
        switch self {
        case .pm15: return 100
        case .pm16: return 0
        case .macWindow: return 0
        default: return 0
        }
    }
    var textPaddingV: CGFloat {
        switch self {
        case .pm15: return 80
        case .pm16: return 60
        case .macWindow: return 48
        default: return 0
        }
    }
    var imageOffsetY: CGFloat {
        switch self {
        case .pm15: return -12
        case .pm16: return -20
        case .macWindow: return 0
        default: return 0
        }
    }

    var screenCornerRadius: CGFloat {
        switch self {
        case .i14: return 92
        case .pm15, .pm16: return 168
        case .iPadL, .iPadP: return 34
        case .macWindow: return 0
        }
    }

    var suggestedBackgroundColor: Color {
        switch self {
        case .i14: return .white
        case .pm15: return Color(white: 0.2) // Dark Titanium
        case .pm16: return .black // Black Titanium
        case .iPadL, .iPadP: return Color(white: 0.9) // Stardust silver
        case .macWindow: return Color(white: 0.12)
        }
    }
}

struct PreviewInput {

    var image: NSImage
    var text: String
    var backgroundColor: Color
    var bezelType: BezelType
    var platform: PreviewPlatform = .ios
    var destSize: CGSize = CGSize(width: 1320, height: 2868) // Default for 16pm

    var textSegments: [String] {
        text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

class PreviewEngine {
    let resourceProvider: ResourceProvider

    init(resourceProvider: ResourceProvider = BundleResourceProvider()) {
        self.resourceProvider = resourceProvider
    }

    @MainActor
    func render(input: PreviewInput) -> NSImage? {
        let compositedImage: NSImage
        let imageFrameWidth: CGFloat

        if input.platform == .macos || input.bezelType == .macWindow {
            guard let desktopImage = renderMacWindow(input: input) else { return nil }
            compositedImage = desktopImage
            imageFrameWidth = min(input.destSize.width - 24, desktopImage.size.width)
        } else {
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
                    .clipShape(RoundedRectangle(cornerRadius: input.bezelType.screenCornerRadius, style: .continuous))

                Image(nsImage: bezelImg)
                    .frame(width: bezelSize.width, height: bezelSize.height)
                    .scaleEffect(bezelScale)
            }
            .padding(0)
            .frame(width: bezelSize.width, height: bezelSize.height)

            let renderer = ImageRenderer(content: compositeContent)
            #if os(macOS)
            renderer.scale = NSScreen.main?.backingScaleFactor ?? 2.0
            #else
            renderer.scale = 3.0
            #endif

            guard let bezeledImage = renderer.nsImage else { return nil }
            compositedImage = bezeledImage
            imageFrameWidth = (input.bezelType == .iPadP || input.bezelType == .iPadL) ? input.destSize.width - 56 : input.destSize.width - 90
        }

        // 3. Final Render with Text and Background
        let isImageOnly = input.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        if isImageOnly {
            let extractedNSColor = extractDominantColor(from: input.image) ?? NSColor(input.bezelType.suggestedBackgroundColor)
            let themeColor = Color(extractedNSColor)
            let secondaryColor = Color(extractedNSColor.darkened(by: 0.15))

            let finalContent = ZStack {
                LinearGradient(
                    colors: [themeColor, secondaryColor],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Image(nsImage: compositedImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: input.platform == .macos ? min(input.destSize.width - 80, compositedImage.size.width) : input.destSize.width - 20)
            }
            .frame(width: input.destSize.width, height: input.destSize.height)

            let finalRenderer = ImageRenderer(content: finalContent)
            return finalRenderer.nsImage
        }

        let textSegments = input.textSegments
        let theme = previewTheme(for: input.backgroundColor)

        let finalContent = VStack(alignment: .center, spacing: 0) {
            VStack(alignment: .center, spacing: textSegments.count > 1 ? 22 : 0) {
                if let headline = textSegments.first {
                    Text(headline)
                        .foregroundStyle(theme.headlineColor)
                        .font(.system(size: 104, weight: .bold))
                        .minimumScaleFactor(0.58)
                        .multilineTextAlignment(.center)
                        .lineSpacing(5)
                        .tracking(-1.2)
                }

                if textSegments.count > 1 {
                    Text(textSegments.dropFirst().joined(separator: "\n"))
                        .foregroundStyle(theme.bodyColor)
                        .font(.system(size: 46, weight: .medium))
                        .minimumScaleFactor(0.68)
                        .multilineTextAlignment(.center)
                        .lineSpacing(12)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: 1120)
            .layoutPriority(1)
            .padding(.top, max(input.bezelType.textPaddingV, input.bezelType == .iPadP || input.bezelType == .iPadL ? 58 : 72))
            .padding(.bottom, input.platform == .macos ? 20 : (input.bezelType == .iPadP || input.bezelType == .iPadL ? 48 : 72))
            .padding(.horizontal, input.bezelType == .iPadP || input.bezelType == .iPadL ? 130 : 100)
            .frame(maxWidth: .infinity)
            .background(theme.headerScrim)

            Spacer(minLength: input.platform == .macos ? 0 : (input.bezelType == .iPadP || input.bezelType == .iPadL ? 18 : 32))

            Image(nsImage: compositedImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: imageFrameWidth)
                .offset(y: input.platform == .macos ? -86 : ((input.bezelType == .iPadP || input.bezelType == .iPadL ? 12 : 22) + input.bezelType.imageOffsetY))
        }
        .background(theme.background)
        .frame(width: input.destSize.width, height: input.destSize.height)

        let finalRenderer = ImageRenderer(content: finalContent)
        return finalRenderer.nsImage
    }

    @MainActor
    private func renderMacWindow(input: PreviewInput) -> NSImage? {
        let cornerRadius: CGFloat = 22
        let shadowRadius: CGFloat = 34
        let screenshotAspect = max(input.image.size.width / max(input.image.size.height, 1), 1)
        let targetWidth = min(input.destSize.width * 0.70, 1980)
        let targetHeight = min(targetWidth / screenshotAspect, input.destSize.height * 0.76)

        let content = ZStack {
            Color.white.opacity(0.04)

            Image(nsImage: input.image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: targetWidth, height: targetHeight)
                .brightness(0.26)
                .contrast(1.03)
                .saturation(1.06)
                .clipped()
        }
        .frame(width: targetWidth, height: targetHeight)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.24), radius: shadowRadius, x: 0, y: 22)

        let renderer = ImageRenderer(content: content)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2.0
        return renderer.nsImage
    }

    @MainActor
    private func previewTheme(for backgroundColor: Color) -> (background: AnyView, headerScrim: AnyView, headlineColor: Color, bodyColor: Color) {
        let nsColor = NSColor(backgroundColor)
        let (_, saturation, brightness, _) = nsColor.hsbComponents
        let topColor = Color(nsColor.lightened(by: brightness > 0.58 ? 0.24 : 0.16).adjustingSaturation(by: saturation < 0.35 ? 0.24 : 0.12))
        let midColor = Color(nsColor.lightened(by: brightness > 0.58 ? 0.10 : 0.06))
        let bottomColor = Color(nsColor.darkened(by: brightness > 0.55 ? 0.12 : 0.08).adjustingSaturation(by: 0.10))
        let accentColor = Color(nsColor.lightened(by: 0.30).adjustingSaturation(by: 0.18))
        let warmGlowColor = Color(red: 1.0, green: 0.72, blue: 0.64).opacity(brightness > 0.62 ? 0.32 : 0.22)
        let coolGlowColor = Color.white.opacity(brightness > 0.62 ? 0.22 : 0.14)
        let headerPlate = AnyView(
            ZStack {
                LinearGradient(
                    colors: [Color.black.opacity(0.34), Color.black.opacity(0.18), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )

                RadialGradient(
                    colors: [Color.white.opacity(0.035), Color.clear],
                    center: .top,
                    startRadius: 30,
                    endRadius: 520
                )
                .blendMode(.screen)
            }
        )

        let background = AnyView(
            ZStack {
                LinearGradient(
                    colors: [topColor, midColor, bottomColor],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [accentColor.opacity(0.36), Color.clear],
                    center: UnitPoint(x: 0.12, y: 0.10),
                    startRadius: 20,
                    endRadius: 760
                )
                .blendMode(.screen)

                RadialGradient(
                    colors: [warmGlowColor, Color.clear],
                    center: UnitPoint(x: 0.86, y: 0.18),
                    startRadius: 12,
                    endRadius: 680
                )
                .blendMode(.screen)

                RadialGradient(
                    colors: [coolGlowColor, Color.clear],
                    center: UnitPoint(x: 0.50, y: 0.88),
                    startRadius: 80,
                    endRadius: 820
                )
                .blendMode(.screen)
            }
        )

        return (
            background: background,
            headerScrim: headerPlate,
            headlineColor: .white,
            bodyColor: Color.white.opacity(0.90)
        )
    }

    private func extractDominantColor(from image: NSImage) -> NSColor? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let ciImage = CIImage(cgImage: cgImage)
        let extent = ciImage.extent
        let filter = CIFilter(name: "CIAreaAverage", parameters: [kCIInputImageKey: ciImage, kCIInputExtentKey: CIVector(cgRect: extent)])
        guard let outputImage = filter?.outputImage else { return nil }

        var bitmap = [UInt8](repeating: 0, count: 4)
        let context = CIContext(options: [.workingColorSpace: NSNull()])
        context.render(outputImage, toBitmap: &bitmap, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: nil)

        return NSColor(red: CGFloat(bitmap[0]) / 255, green: CGFloat(bitmap[1]) / 255, blue: CGFloat(bitmap[2]) / 255, alpha: CGFloat(bitmap[3]) / 255)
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

extension NSColor {
    var hsbComponents: (hue: CGFloat, saturation: CGFloat, brightness: CGFloat, alpha: CGFloat) {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        return (hue, saturation, brightness, alpha)
    }

    func darkened(by amount: CGFloat = 0.2) -> NSColor {
        let components = hsbComponents
        return NSColor(hue: components.hue, saturation: components.saturation, brightness: max(components.brightness - amount, 0), alpha: components.alpha)
    }

    func lightened(by amount: CGFloat = 0.12) -> NSColor {
        let components = hsbComponents
        return NSColor(hue: components.hue, saturation: components.saturation, brightness: min(components.brightness + amount, 1), alpha: components.alpha)
    }

    func adjustingSaturation(by amount: CGFloat) -> NSColor {
        let components = hsbComponents
        return NSColor(hue: components.hue, saturation: min(max(components.saturation + amount, 0), 1), brightness: components.brightness, alpha: components.alpha)
    }
}
