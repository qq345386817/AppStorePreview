//
//  String+PK.swift
//  AppStorePreview
//
//  Created by PK on 2024/6/11.
//

import Foundation

#if os(macOS)
import AppKit
typealias UIPasteboard = NSPasteboard
#else
import UIKit
#endif

extension String {
    
    /// 切分文本：把字符串切分为若干个子串，子串长度为 maxLength，长度不足的，最后一个子串不补
    func split(into maxLength: Int) -> [String] {
        var startIndex = self.startIndex
        var subStrings = [String]()
        
        while startIndex < self.endIndex {
            let endIndex = self.index(startIndex, offsetBy: maxLength, limitedBy: self.endIndex) ?? self.endIndex
            let substring = self[startIndex..<endIndex]
            subStrings.append(String(substring))
            startIndex = endIndex
        }
        
        return subStrings
    }
    
    var lastPathComponent: String {
        return String(self.split(separator: "/").last ?? "")
    }
    
    static var bundleIdentifier: String {
        return (Bundle.main.infoDictionary?[kCFBundleIdentifierKey as String] as? String) ?? "com.example.AppStorePreview"
    }
    
    static var stringFromPasteboard: String? {
#if os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.string(forType: .string)
#else
        return UIPasteboard.general.string
#endif
    }
    
    func copyToPasteboard() {
#if os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(self, forType: .string)
#else
        UIPasteboard.general.string = self
#endif
    }
    
    static func tmpDirURL() -> URL {
        let fileManager = FileManager.default
        if let tmpDirURL = try? fileManager.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true) {
            return tmpDirURL
        }
        fatalError("URLForDirectory() failed")
    }
    
    static func tmpDirURL(_ filename: String, ext: String) -> URL {
        return tmpDirURL().appendingPathComponent(filename).appendingPathExtension(ext)
    }
}

extension String {
    
    /// Entry point for localization. First checks the external JSON file, then falls back to the app's bundle.
    static func localized(_ key: String, language: String) -> String {
        // 1. Try external translation
        if let external = ExternalTranslationManager.shared.translate(key: key, language: language) {
            return external
        }
        
        // 2. Fallback to Bundle.main
        guard let path = Bundle.main.path(forResource: language, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return String(localized: String.LocalizationValue(key))
        }
        return NSLocalizedString(key, tableName: nil, bundle: bundle, value: "", comment: "")
    }
}

/// Helper to load translations from an external JSON file (PreviewTranslations.json).
/// This file is expected to be in the main bundle during development but ignored by Git.
private class ExternalTranslationManager {
    static let shared = ExternalTranslationManager()
    
    private var translations: [String: [String: String]] = [:]
    
    private init() {
        load()
    }
    
    private func load() {
        guard let url = Bundle.main.url(forResource: "PreviewTranslations", withExtension: "json") else {
            return
        }
        
        do {
            let data = try Data(contentsOf: url)
            self.translations = try JSONDecoder().decode([String: [String: String]].self, from: data)
        } catch {
            print("Failed to load PreviewTranslations.json: \(error)")
        }
    }
    
    func translate(key: String, language: String) -> String? {
        // Handle language codes (e.g., zh-Hans-CN -> zh-Hans)
        let baseLang = language.components(separatedBy: "-").prefix(2).joined(separator: "-")
        
        if let dict = translations[key] {
            // Try exact match (e.g., zh-Hans)
            if let val = dict[language] { return val }
            // Try base language match (e.g., zh)
            let shortLang = language.components(separatedBy: "-").first ?? ""
            if let val = dict[shortLang] { return val }
            // Try normalized match (e.g., zh-Hans from zh-Hans-US)
            if let val = dict[baseLang] { return val }
        }
        return nil
    }
}
