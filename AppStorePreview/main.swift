//
//  main.swift
//  AppStorePreview
//
//  Created by PK on 2026/4/9.
//

import SwiftUI
import AppKit

@MainActor
struct Launcher {
    static func launch() {
        let args = CommandLine.arguments
        
        // Define our supported CLI flags
        let cliFlags = ["--input", "--config", "--help", "-h"]
        
        // Check if any of our supported flags are present in the arguments.
        // This avoids incorrectly entering CLI mode when the OS or Xcode passes default arguments 
        // (e.g., -NSDocumentRevisionsDebugMode YES) during a normal App launch.
        let isCLIUsage = args.contains { arg in
            cliFlags.contains(arg)
        }
        
        if isCLIUsage {
            // Run in CLI Mode
            CLIHandler.run()
            exit(0)
        } else {
            // Run in GUI Mode
            AppStorePreviewApp.main()
        }
    }
}

// Top-level code in main.swift runs on the main thread.
// We use assumeIsolated to bridge the gap between non-isolated top-level code and the @MainActor Launcher.
MainActor.assumeIsolated {
    Launcher.launch()
}
