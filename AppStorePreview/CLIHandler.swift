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
            runBatch(configPath: configPath)
        } else if let manifestPath = params["--manifest"] {
            runManifest(manifestPath: manifestPath)
        } else if let input = params["--input"], let output = params["--output"] {
            runSingle(input: input, output: output, params: params)
        } else {
            printUsage()
        }
    }

    static func printUsage() {
        print("""
        AppStorePreview CLI (asp)

        Usage:
          asp --input <path> --output <path> --text <text> [options]
          asp --config <path>
          asp --manifest <path>

        Options:
          --input <path>      Source screenshot PNG.
          --output <path>     Output PNG path.
          --text <string>     Marketing text, supports \n.
          --bezel <type>      14, 15pm, 16pm, iPadL, iPadP, mac.
          --bg <color>        Hex color or asset color name.
          --platform <type>   ios or macos.
          --config <path>     Batch JSON config.
          --manifest <path>   JSON array of batch configs to run in one pass.
          --help, -h          Show help.
        """)
    }

    @MainActor
    static func runSingle(input: String, output: String, params: [String: String]) {
        let inputURL = URL(fileURLWithPath: input)
        let outputURL = URL(fileURLWithPath: output)
        let text = params["--text"] ?? ""
        let bezelType = BezelType(cliValue: params["--bezel"] ?? "16pm") ?? .pm16
        let backgroundColor = Color.cliColor(params["--bg"] ?? "#000000")
        let platform = PreviewPlatform(cliValue: params["--platform"])
        render(inputURL: inputURL, outputURL: outputURL, text: text, bezelType: bezelType, backgroundColor: backgroundColor, platform: platform)
    }

    @MainActor
    static func runBatch(configPath: String) {
        guard let context = loadBatchContext(configPath: configPath) else { return }
        renderBatch(context.config, baseDir: context.baseDir)
    }

    @MainActor
    static func runManifest(manifestPath: String) {
        let manifestURL = URL(fileURLWithPath: manifestPath).standardizedFileURL
        let accessed = manifestURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                manifestURL.stopAccessingSecurityScopedResource()
            }
        }

        let data: Data
        do {
            data = try Data(contentsOf: manifestURL)
        } catch {
            print("Error: Could not read manifest at \(manifestPath): \(error.localizedDescription)")
            return
        }

        let manifest: PreviewBatchManifest
        do {
            manifest = try JSONDecoder().decode(PreviewBatchManifest.self, from: data)
        } catch {
            print("Error: Invalid manifest format: \(error.localizedDescription)")
            return
        }

        let baseDir = manifestURL.deletingLastPathComponent()
        for configPath in manifest.configs {
            let resolvedURL = URL(fileURLWithPath: configPath, relativeTo: baseDir).standardizedFileURL
            print("Running batch config: \(resolvedURL.path)")
            guard let context = loadBatchContext(configURL: resolvedURL) else { continue }
            renderBatch(context.config, baseDir: context.baseDir)
        }
    }

    private static func loadBatchContext(configPath: String) -> (config: PreviewBatchConfig, baseDir: URL)? {
        let configURL = URL(fileURLWithPath: configPath).standardizedFileURL
        return loadBatchContext(configURL: configURL)
    }

    private static func loadBatchContext(configURL: URL) -> (config: PreviewBatchConfig, baseDir: URL)? {
        let accessed = configURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                configURL.stopAccessingSecurityScopedResource()
            }
        }

        let data: Data
        do {
            data = try Data(contentsOf: configURL)
        } catch {
            print("Error: Could not read config at \(configURL.path): \(error.localizedDescription)")
            return nil
        }
        guard let config = try? JSONDecoder().decode(PreviewBatchConfig.self, from: data) else {
            print("Error: Invalid config format at \(configURL.path)")
            return nil
        }

        return (config, configURL.deletingLastPathComponent())
    }

    @MainActor
    private static func renderBatch(_ config: PreviewBatchConfig, baseDir: URL) {
        let baseOutput = config.outputDirectory.map { URL(fileURLWithPath: $0, relativeTo: baseDir).standardizedFileURL }
        let defaultBezel = BezelType(cliValue: config.defaultBezel ?? "16pm") ?? .pm16

        for item in config.items {
            let inputURL = URL(fileURLWithPath: item.input, relativeTo: baseDir).standardizedFileURL
            let outputURL: URL
            if let output = item.output, !output.isEmpty {
                outputURL = URL(fileURLWithPath: output, relativeTo: baseDir).standardizedFileURL
            } else if let baseOutput {
                outputURL = baseOutput.appendingPathComponent(inputURL.deletingPathExtension().lastPathComponent + ".png")
            } else {
                outputURL = inputURL.deletingLastPathComponent().appendingPathComponent(inputURL.deletingPathExtension().lastPathComponent + "-preview.png")
            }

            let bezelType = BezelType(cliValue: item.bezel ?? config.defaultBezel ?? "16pm") ?? defaultBezel
            let backgroundColor = Color.cliColor(item.background ?? "#000000")
            let platform = PreviewPlatform(cliValue: item.platform ?? config.defaultPlatform)
            let destSize: CGSize?
            if let destWidth = item.destWidth, let destHeight = item.destHeight {
                destSize = CGSize(width: destWidth, height: destHeight)
            } else {
                destSize = nil
            }
            render(inputURL: inputURL, outputURL: outputURL, text: item.text ?? "", bezelType: bezelType, backgroundColor: backgroundColor, platform: platform, destSize: destSize)
        }
    }

    @MainActor
    private static func render(inputURL: URL, outputURL: URL, text: String, bezelType: BezelType, backgroundColor: Color, platform: PreviewPlatform, destSize explicitDestSize: CGSize? = nil) {
        let resolvedInputURL = inputURL.standardizedFileURL
        let accessed = resolvedInputURL.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                resolvedInputURL.stopAccessingSecurityScopedResource()
            }
        }

        guard let nsImage = NSImage(contentsOf: resolvedInputURL) else {
            print("Error: Could not load input image at \(resolvedInputURL.path)")
            return
        }

        let engine = PreviewEngine()
        let defaultDestSize: CGSize
        if platform == .macos {
            defaultDestSize = CGSize(width: 2880, height: 1800)
        } else if bezelType == .iPadP || bezelType == .iPadL {
            defaultDestSize = CGSize(width: 2048, height: 2732)
        } else {
            defaultDestSize = CGSize(width: 1320, height: 2868)
        }
        let previewInput = PreviewInput(image: nsImage, text: text, backgroundColor: backgroundColor, bezelType: bezelType, platform: platform, destSize: explicitDestSize ?? defaultDestSize)
        print("Rendering \(resolvedInputURL.lastPathComponent) -> \(outputURL.path)...")
        guard let result = engine.render(input: previewInput) else {
            print("Error: Rendering failed for \(resolvedInputURL.path)")
            return
        }

        guard let data = PreviewEngine.pngData(from: result, backgroundColor: NSColor(backgroundColor)) else {
            print("Error: Failed to encode PNG for \(resolvedInputURL.path)")
            return
        }

        do {
            try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: outputURL)
            print("Saved to \(outputURL.path)")
        } catch {
            print("Error: Failed to write \(outputURL.path): \(error)")
        }
    }
}
