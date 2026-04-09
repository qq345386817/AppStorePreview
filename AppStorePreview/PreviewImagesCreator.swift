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
    @State var showSheet: Bool = false
    
    @State private var alerting: Bool = false
    @State private var errorMessage: String = ""
    
    @State private var resultImages: [ExportDocument] = []
    @State var exporting: Bool = false
    
    let bezelType: BezelType = .pm16
    let engine = PreviewEngine()

    let languages = ["ar-SA", "de-DE", "en", "es-ES", "fr-FR", "ja", "ko", "zh-Hans", "zh-Hant"]
    
    var body: some View {
        VStack {
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(languages, id: \.self) { language in
                        VStack(alignment: .leading) {
                            Text(language)
                                .font(.headline)
                                .padding(.leading)
                            
                            ScrollView(.horizontal) {
                                HStack {
                                    ForEach(resultImages.filter { $0.language == language }, id: \.self) { img in
                                        Image(nsImage: img.previewImage ?? NSImage())
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(height: 500)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                }
            }
            .frame(height: 600)
            
            HStack {
                Spacer()
                Text("Select Images")
                    .font(.title2)
                    .contentShape(Rectangle())
                Text("Export Images")
                    .font(.title2)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        exporting = true
                    }
                Spacer()
            }
        }
        .padding()
        .frame(width: 900, height: 694)
        .onAppear {
            loadImages()
        }
        .modifier(ExporterModifier(exporting: $exporting, documents: $resultImages, contentType: .constant(.image)))
        .alert(errorMessage, isPresented: $alerting) {
            Button("OK", role: .cancel) { }
        }
    }
    
    struct PreviewConfigItem: Codable {
        let imageName: String
        let textKey: String
        let bkColorName: String
        let language: String
    }
    
    let destSize = CGSize(width: 1320, height: 2868)
    
    @MainActor
    private func loadImages() {
        let items = loadConfig()
        resultImages = []
        
        for item in items {
            guard let imageUrl = Bundle.main.url(forResource: item.imageName, withExtension: "png") else {
                track("Image not found: \(item.imageName)")
                continue
            }
            
            guard let nsImage = image(from: imageUrl) else { continue }
            
            let localizedText = String.localized(item.textKey, language: item.language)
            let color = Color(item.bkColorName)
            
            let input = PreviewInput(
                image: nsImage,
                text: localizedText,
                backgroundColor: color,
                bezelType: bezelType,
                destSize: destSize
            )
            
            if let resultImage = engine.render(input: input) {
                let fileName = "\(item.imageName).png"
                let nsBkColor = NSColor(color)
                let expDoc = ExportDocument(documentUrl: imageUrl, previewImage: resultImage, fileName: fileName, language: item.language, backgroundColor: nsBkColor)
                resultImages.append(expDoc)
            }
        }
    }
    
    private func loadConfig() -> [PreviewConfigItem] {
        guard let url = Bundle.main.url(forResource: "PreviewConfig", withExtension: "json") else {
            track("PreviewConfig.json not found")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([PreviewConfigItem].self, from: data)
        } catch {
            track("Failed to decode PreviewConfig.json: \(error)")
            return []
        }
    }
}

extension PreviewImagesCreator {
    func image(from url: URL) -> NSImage? {
        if url.startAccessingSecurityScopedResource() {
            guard let image = NSImage(contentsOf: url) else {
                handleError(RuntimeError("Get image nil after access security."))
                return nil
            }
            
            url.stopAccessingSecurityScopedResource()
            return image
        }
        
        if let image = NSImage(contentsOf: url) {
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

#Preview {
    PreviewImagesCreator()
}
