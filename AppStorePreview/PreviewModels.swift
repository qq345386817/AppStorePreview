import Foundation
import SwiftUI
import AppKit

struct PreviewBatchConfig: Codable {
    var outputDirectory: String?
    var defaultBezel: String?
    var defaultPlatform: String?
    var items: [PreviewBatchItem]
}

struct PreviewBatchItem: Codable {
    var input: String
    var output: String?
    var text: String?
    var bezel: String?
    var background: String?
    var language: String?
    var platform: String?
    var destWidth: Double?
    var destHeight: Double?
}

struct PreviewConfig: Codable {
    var outputDirectory: String?
    var defaultBezel: String?
    var items: [PreviewConfigItem]
}

struct PreviewConfigItem: Codable, Hashable {
    var imageName: String
    var textKey: String
    var bkColorName: String
    var language: String
    var bezel: String?
}

extension PreviewConfigItem {
    var backgroundColorValue: String { bkColorName }
}

enum PreviewPlatform: String, Codable {
    case ios
    case macos

    init(cliValue: String?) {
        switch cliValue?.lowercased() {
        case "mac", "macos", "osx": self = .macos
        default: self = .ios
        }
    }
}

extension BezelType {
    init?(cliValue: String) {
        switch cliValue.lowercased() {
        case "14": self = .i14
        case "15pm": self = .pm15
        case "16pm": self = .pm16
        case "ipadl": self = .iPadL
        case "ipadp": self = .iPadP
        case "mac", "macwindow": self = .macWindow
        default: return nil
        }
    }
}

extension Color {
    static func cliColor(_ value: String) -> Color {
        if value.hasPrefix("#") {
            return Color(hex: value)
        }
        return Color(value)
    }
}

extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
