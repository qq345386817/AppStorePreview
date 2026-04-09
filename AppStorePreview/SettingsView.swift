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
        VStack(alignment: .leading, spacing: 30) {
            Text("Terminal Integration (CLI)")
                .font(.largeTitle)
                .bold()
            
            Text("AppStorePreview includes a powerful Command Line Interface (CLI) called **asp**. You can install it to your terminal for automated workflows.")
                .font(.body)
                .foregroundColor(.secondary)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 15) {
                Label("Method 1: Global Installation (Recommended)", systemImage: "globe")
                    .font(.headline)
                
                Text("Installs to `/usr/local/bin`. Requires administrator privileges.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    CodeBlockView(code: "sudo ln -f -s \"\(appPath)\" /usr/local/bin/asp")
                    Button(action: {
                        copyToClipboard("sudo ln -f -s \"\(appPath)\" /usr/local/bin/asp")
                    }) {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: 15) {
                Label("Method 2: User Installation (No Admin)", systemImage: "person")
                    .font(.headline)
                
                Text("Installs to `~/bin` and adds to your `.zshrc` profile.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    CodeBlockView(code: "mkdir -p ~/bin && ln -f -s \"\(appPath)\" ~/bin/asp && echo 'export PATH=\"$HOME/bin:$PATH\"' >> ~/.zshrc")
                    Button(action: {
                        copyToClipboard("mkdir -p ~/bin && ln -f -s \"\(appPath)\" ~/bin/asp && echo 'export PATH=\"$HOME/bin:$PATH\"' >> ~/.zshrc")
                    }) {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                }
            }
            
            Spacer()
            
            HelpSectionView()
        }
        .padding(40)
        .frame(maxWidth: 800)
        .alert(alertMessage, isPresented: $showingCopyAlert) {
            Button("OK", role: .cancel) { }
        }
    }
    
    func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        alertMessage = "Command copied to clipboard! Paste it into your terminal to finish installation."
        showingCopyAlert = true
    }
}

struct CodeBlockView: View {
    let code: String
    
    var body: some View {
        Text(code)
            .font(.system(.body, design: .monospaced))
            .padding(12)
            .background(Color.black.opacity(0.1))
            .cornerRadius(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
    }
}

struct HelpSectionView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Verification")
                .font(.headline)
            Text("Run `asp --help` in terminal to verify the installation.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.blue.opacity(0.05))
        .cornerRadius(10)
    }
}

#Preview {
    SettingsView()
}
