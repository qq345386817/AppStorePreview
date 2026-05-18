//
//  SettingsView.swift
//  AppStorePreview
//
//  Created by PK on 2026/4/9.
//

import SwiftUI

struct SettingsView: View {
    @State private var showingCopyAlert = false
    @State private var alertMessage = ""

    var appPath: String {
        Bundle.main.executablePath ?? "/Applications/AppStorePreview.app/Contents/MacOS/AppStorePreview"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("CLI Integration")
                .font(.largeTitle)
                .bold()

            Text("AppStorePreview can run as a visual app or as the asp command-line tool. The CLI and app now share the same rendering pipeline.")
                .foregroundColor(.secondary)

            Divider()

            GroupBox("Install asp") {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Global")
                    CodeRow(code: "sudo ln -f -s \"\(appPath)\" /usr/local/bin/asp")
                    Text("User")
                    CodeRow(code: "mkdir -p ~/bin && ln -f -s \"\(appPath)\" ~/bin/asp && echo 'export PATH=\"$HOME/bin:$PATH\"' >> ~/.zshrc")
                }
            }

            GroupBox("CLI usage") {
                VStack(alignment: .leading, spacing: 12) {
                    CodeRow(code: "asp --input screen.png --output result.png --text \"New Feature\\nCheck it out\" --bezel 16pm --bg \"#1A2B3C\"")
                    CodeRow(code: "asp --config PreviewBatchConfig.example.json")
                }
            }

            Spacer()

            HStack {
                Button("Copy install command") {
                    copyToClipboard("sudo ln -f -s \"\(appPath)\" /usr/local/bin/asp")
                }
                Button("Copy help command") {
                    copyToClipboard("asp --help")
                }
            }
        }
        .padding(40)
        .frame(maxWidth: 860)
        .alert(alertMessage, isPresented: $showingCopyAlert) {
            Button("OK", role: .cancel) { }
        }
    }

    func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        alertMessage = "Copied to clipboard."
        showingCopyAlert = true
    }
}

struct CodeRow: View {
    let code: String

    var body: some View {
        Text(code)
            .font(.system(.body, design: .monospaced))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black.opacity(0.08))
            .cornerRadius(8)
            .textSelection(.enabled)
    }
}

#Preview {
    SettingsView()
}
