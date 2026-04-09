//
//  CLIHandler.swift
//  AppStorePreview
//
//  Created by PK on 2026/4/9.
//

import Foundation
import SwiftUI
import AppKit

class CLIHandler {
    @MainActor
    static func run() {
        let args = CommandLine.arguments
        
        // Simple argument parser
        var params: [String: String] = [:]
        var i = 1
        while i < args.count {
            let arg = args[i]
            if arg == "-h" || arg == "--help" {
                printUsage()
                exit(0)
            }
            if arg.hasPrefix("--"), i + 1 < args.count {
                params[arg] = args[i + 1]
                i += 2
            } else {
                i += 1
            }
        }
        
        if let configPath = params["--config"] {
            runBatch(configPath: configPath, params: params)
        } else if let input = params["--input"], let output = params["--output"] {
            runSingle(input: input, output: output, params: params)
        } else {
            printUsage()
        }
    }
    
    static func printUsage() {
        print("""
        AppStorePreview CLI (asp) - Generate App Store assets from the terminal.
        
        Usage:
          asp --input <path> --output <path> --text <text> [options]
          
          Batch (using config):
          asp --config <path>
        
        Options:
          --input <path>      Path to the source screenshot (PNG).
          --output <path>     Path where the rendered preview will be saved.
          --text <string>     Marketing text to display (supports \\n for new lines).
          --bezel <type>      Device bezel: 14, 15pm, 16pm (default), iPadL, iPadP.
          --bg <color>        Background color: Hex (#RRGGBB) or named asset.
          --help, -h          Show this help message.
        
        Example:
          asp --input screen.png --output result.png --text "New Feature\\nCheck it out" --bezel 16pm --bg "#1A2B3C"
        """)
    }
    
    @MainActor
    static func runSingle(input: String, output: String, params: [String: String]) {
        let inputURL = URL(fileURLWithPath: input)
        let outputURL = URL(fileURLWithPath: output)
        
        guard let nsImage = NSImage(contentsOf: inputURL) else {
            print("Error: Could not load input image at \(input)")
            return
        }
        
        let text = params["--text"] ?? ""
        let bezelStr = params["--bezel"] ?? "16pm"
        let bgStr = params["--bg"] ?? "#000000"
        
        let bezelType: BezelType
        switch bezelStr {
        case "14": bezelType = .i14
        case "15pm": bezelType = .pm15
        case "16pm": bezelType = .pm16
        case "iPadL": bezelType = .iPadL
        case "iPadP": bezelType = .iPadP
        default:
            print("Warning: Unknown bezel type \(bezelStr), defaulting to 16pm")
            bezelType = .pm16
        }
        
        let backgroundColor: Color
        if bgStr.hasPrefix("#") {
            backgroundColor = Color(hex: bgStr)
        } else {
            backgroundColor = Color(bgStr) // Try asset color
        }
        
        let engine = PreviewEngine()
        let previewInput = PreviewInput(
            image: nsImage,
            text: text,
            backgroundColor: backgroundColor,
            bezelType: bezelType
        )
        
        print("Rendering \(input) -> \(output)...")
        if let result = engine.render(input: previewInput) {
            let nsColor = NSColor(backgroundColor)
            if let data = PreviewEngine.pngData(from: result, backgroundColor: nsColor) {
                do {
                    try data.write(to: outputURL)
                    print("Successfully saved to \(output)")
                } catch {
                    print("Error: Failed to write to \(output): \(error)")
                }
            }
        } else {
            print("Error: Rendering failed")
        }
    }
    
    @MainActor
    static func runBatch(configPath: String, params: [String: String]) {
        print("Batch processing not yet fully implemented in CLI handler. Use single mode for now.")
        // This will be expanded if needed or if user provides more batch logic
    }
}
