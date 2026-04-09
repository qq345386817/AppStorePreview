//
//  ResourceProvider.swift
//  AppStorePreview
//
//  Created by PK on 2026/4/9.
//

import SwiftUI
import AppKit

protocol ResourceProvider {
    func loadBezel(type: BezelType) -> NSImage?
    func loadColor(name: String) -> Color?
    func localizedString(_ key: String, language: String) -> String
}

class BundleResourceProvider: ResourceProvider {
    func loadBezel(type: BezelType) -> NSImage? {
        guard let url = Bundle.main.url(forResource: "Bezels/\(type.fileName)", withExtension: "png") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }
    
    func loadColor(name: String) -> Color? {
        return Color(name)
    }
    
    func localizedString(_ key: String, language: String) -> String {
        return String.localized(key, language: language)
    }
}

class FileSystemResourceProvider: ResourceProvider {
    let baseDir: URL
    
    init(baseDir: URL) {
        self.baseDir = baseDir
    }
    
    func loadBezel(type: BezelType) -> NSImage? {
        let url = baseDir.appendingPathComponent("AppStorePreview/Bezels/\(type.fileName).png")
        return NSImage(contentsOf: url)
    }
    
    func loadColor(name: String) -> Color? {
        // In CLI, "name" might be a color name or a hex code
        if name.hasPrefix("#") {
            return Color(hex: name)
        }
        // Fallback or mapping for named colors if assets not available
        return nil
    }
    
    func localizedString(_ key: String, language: String) -> String {
        // Simplified localization for CLI if .strings files are accessible
        // For now, return the key or search in potential paths
        return key
    }
}

// Hex Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
