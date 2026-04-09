//
//  PreviewVideoCreator.swift
//  AppStorePreview
//
//  Created by PK on 2025/8/11.
//

import SwiftUI

struct PreviewVideoCreator: View {
    @State var showSheet: Bool = false
    
    @State private var alerting: Bool = false
    @State private var errorMessage: String = ""
    
    @State private var images: [NSImage] = []
    let generator = VideoGenerator()
    @State private var documents: [ExportDocument] = []
    @State var exporting: Bool = false
    
    var body: some View {
        VStack {
            ScrollView(.horizontal) {
                HStack {
                    ForEach(images, id: \.self) { img in
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    }
                }
            }
            .frame(height: 600)
            
            HStack {
                Spacer()
                Text("Select Images")
                    .font(.title2)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        showSheet = true
                    }
                
                Spacer()
                
                Text("Export Video")
                    .font(.title2)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        handleExport()
                    }
                Spacer()
            }
        }
        .padding()
        .frame(width: 900, height: 694)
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
            images = []
            for (index, url) in urls.enumerated() {
                if index < 0 {
                    continue
                }
                if let resultImage = image(from: url) {
//                    let fileName = url.lastPathComponent
                    images.append(resultImage)
                }
            }
        case .failure(let error):
            track(error)
            errorMessage = error.localizedDescription
            alerting = true
        }
    }
    
    func handleExport() {
//        toasting = true
        Task {
            do {
                try await generator.getVideo(from: images) { document in
                    documents = [document]
 //                    toasting = false
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        exporting = true
                    }
                }
            } catch {
//                toasting = false
                handleError(error)
            }
        }
    }
}

extension PreviewVideoCreator {
    func image(from url: URL) -> NSImage? {
        if url.startAccessingSecurityScopedResource() {
            guard let image = NSImage(contentsOf: url) else {
                handleError(RuntimeError("Get image nil after access security."))
                return nil
            }
            
            url.stopAccessingSecurityScopedResource()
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
