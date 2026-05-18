//
//  PreviewVideoCreator.swift
//  AppStorePreview
//
//  Created by PK on 2025/8/11.
//

import SwiftUI
import AppKit
import SwiftUIPHPicker

struct PreviewVideoCreator: View {
    @State private var showSheet: Bool = false
    @State private var alerting: Bool = false
    @State private var errorMessage: String = ""
    @State private var images: [NSImage] = []
    @State private var documents: [PreviewExportDocument] = []
    @State private var exporting: Bool = false
    @State private var statusMessage: String = "Choose images, then export a preview video."

    let generator = VideoGenerator()

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Get Preview Video").font(.title2).bold()
                    Text(statusMessage).font(.subheadline).foregroundColor(.secondary)
                }
                Spacer()
                Button("Select Images") { showSheet = true }
                Button("Export Video") { handleExport() }
                    .disabled(images.isEmpty)
            }

            ScrollView(.horizontal) {
                HStack {
                    ForEach(images, id: \.self) { img in
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 500)
                    }
                }
            }
            .frame(height: 560)
        }
        .padding()
        .frame(width: 980, height: 720)
        .modifier(PHPickerModifier(showSheet: $showSheet, pickerHandler: { result in
            didSelect(result)
        }))
        .modifier(ExporterModifier(exporting: $exporting, documents: $documents, contentType: .constant(.video)))
        .alert(errorMessage, isPresented: $alerting) {
            Button("OK", role: .cancel) { }
        }
    }

    @MainActor
    private func didSelect(_ result: Result<[URL], any Error>) {
        switch result {
        case .success(let urls):
            images = urls.compactMap { image(from: $0) }
            statusMessage = "Loaded \(images.count) images."
        case .failure(let error):
            handleError(error)
        }
    }

    func handleExport() {
        Task {
            do {
                try await generator.getVideo(from: images) { document in
                    documents = [document]
                    statusMessage = "Video rendered successfully."
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        exporting = true
                    }
                }
            } catch {
                handleError(error)
            }
        }
    }
}

extension PreviewVideoCreator {
    func image(from url: URL) -> NSImage? {
        if url.startAccessingSecurityScopedResource() {
            defer { url.stopAccessingSecurityScopedResource() }
            guard let image = NSImage(contentsOf: url) else {
                handleError(RuntimeError("Get image nil after access security."))
                return nil
            }
            return image
        }
        handleError(RuntimeError("Start access security failed."))
        return nil
    }

    func handleError(_ error: Error) {
        track(error)
        errorMessage = error.localizedDescription
        alerting = true
    }
}
