//
//  AppStorePreviewApp.swift
//  AppStorePreview
//
//  Created by PK on 2024/6/29.
//

import SwiftUI

struct AppStorePreviewApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct RuntimeError: LocalizedError {
    let description: String

    init(_ description: String) {
        self.description = description
    }

    var errorDescription: String? {
        description
    }
}

public func track(_ items: Any..., separator: String = " ", terminator: String = "\n", file: String = #file, line: Int = #line, function: String = #function) {
    Swift.print("<\(file.lastPathComponent):\(line)> \(function): ", terminator: "")
    let output = items.map { "\($0)" }.joined(separator: separator)
    Swift.print(output, terminator: terminator)
}
