//
//  PreviewImagesCreator.swift
//  AppStorePreview
//
//  Created by PK on 2024/6/29.
//

import SwiftUI
import SwiftUIPHPicker
import Photos
import AppKit

struct PreviewImagesCreator: View {
    @State private var showSheet = false
    @State private var alerting = false
    @State private var errorMessage = ""
    @State private var resultImages: [PreviewExportDocument] = []
    @State private var exporting = false
    @State private var statusMessage = "Drop or choose a PreviewConfig.json to generate previews."

    let engine = PreviewEngine()

    var body: some View {
        VStack(spacing: 16) {
            headerView
            PreviewImageListView(documents: resultImages)
        }
        .padding()
        .frame(width: 980, height: 720)
        .onAppear { loadBundledConfig() }
        .modifier(PHPickerModifier(showSheet: $showSheet, pickerHandler: didSelect))
        .modifier(ExporterModifier(exporting: $exporting, documents: $resultImages, contentType: .constant(.image)))
        .alert(errorMessage, isPresented: $alerting) {
            Button("OK", role: .cancel) { }
        }
    }

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Get Preview Images")
                    .font(.title2).bold()
                Text(statusMessage)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button("Load Config") { showSheet = true }
            Button("Export Images") { exporting = true }
                .disabled(resultImages.isEmpty)
        }
    }

    let destSize = CGSize(width: 1320, height: 2868)

    @MainActor
    private func loadBundledConfig() {
        guard let url = Bundle.main.url(forResource: "PreviewConfig", withExtension: "json") else {
            statusMessage = "No bundled PreviewConfig.json found yet."
            return
        }
        loadConfig(from: url)
    }

    @MainActor
    private func didSelect(_ result: Result<[URL], any Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            loadConfig(from: url)
        case .failure(let error):
            handleError(error)
        }
    }

    @MainActor
    private func loadConfig(from url: URL) {
        resultImages = []
        statusMessage = "Rendering from \(url.lastPathComponent)..."

        guard let data = try? Data(contentsOf: url) else {
            handleError(RuntimeError("Could not read config: \(url.path)"))
            return
        }
        guard let items = try? JSONDecoder().decode([PreviewConfigItem].self, from: data) else {
            handleError(RuntimeError("Invalid PreviewConfig.json format"))
            return
        }

        let baseURL = url.deletingLastPathComponent()

        for item in items {
            let imageURL = baseURL.appendingPathComponent(item.imageName).appendingPathExtension("png")
            guard let nsImage = image(from: imageURL) else { continue }

            let localizedText = item.textKey.isBlank ? "" : String.localized(item.textKey, language: item.language)
            let bezelType = BezelType(cliValue: item.bezel ?? "16pm") ?? .pm16
            let color = Color.cliColor(item.backgroundColorValue)

            let input = PreviewInput(image: nsImage, text: localizedText, backgroundColor: color, bezelType: bezelType, destSize: destSize)
            if let resultImage = engine.render(input: input) {
                let isImageOnly = localizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                let nsBkColor = isImageOnly ? NSColor(bezelType.suggestedBackgroundColor) : NSColor(color)
                let expDoc = PreviewExportDocument(image: resultImage, fileName: "\(item.imageName).png", backgroundColor: nsBkColor)
                resultImages.append(expDoc)
            }
        }

        statusMessage = "Rendered \(resultImages.count) previews from \(items.count) config items."
    }

    func image(from url: URL) -> NSImage? {
        if url.startAccessingSecurityScopedResource() {
            defer { url.stopAccessingSecurityScopedResource() }
            guard let image = NSImage(contentsOf: url) else {
                handleError(RuntimeError("Get image nil after access security."))
                return nil
            }
            return image
        }

        if let image = NSImage(contentsOf: url) { return image }
        handleError(RuntimeError("Start access security failed."))
        return nil
    }

    func handleError(_ error: Error) {
        track(error)
        errorMessage = error.localizedDescription
        alerting = true
    }
}

private struct PreviewImageListView: NSViewRepresentable {
    let documents: [PreviewExportDocument]

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.documentView = context.coordinator.stackView
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        let stack = context.coordinator.stackView
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for doc in documents {
            stack.addArrangedSubview(makeRow(for: doc))
        }
        stack.layoutSubtreeIfNeeded()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        let stackView: NSStackView = {
            let v = NSStackView()
            v.orientation = .vertical
            v.alignment = .leading
            v.spacing = 20
            v.translatesAutoresizingMaskIntoConstraints = false
            return v
        }()
    }

    private func makeRow(for document: PreviewExportDocument) -> NSView {
        let container = NSView()
        let title = NSTextField(labelWithString: document.fileName)
        title.font = .boldSystemFont(ofSize: 14)
        let imageView = NSImageView(image: document.image)
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.heightAnchor.constraint(equalToConstant: 500).isActive = true

        let stack = NSStackView(views: [title, imageView])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            imageView.widthAnchor.constraint(lessThanOrEqualToConstant: 900)
        ])
        return container
    }
}

#Preview {
    PreviewImagesCreator()
}
