//
//  ExporterModifier.swift
//  AppStorePreview
//
//  Created by PK on 2024/7/1.
//

import SwiftUI
import UniformTypeIdentifiers

struct ExporterModifier: ViewModifier {
    @Binding var exporting: Bool
    @Binding var documents: [PreviewExportDocument]
    @Binding var contentType: UTType
    
    func body(content: Content) -> some View {
#if os(macOS)
        if 1 == documents.count {
            // When export single file whith `documents` method, the fileName will not be setted.
            content
                .fileExporter(isPresented: $exporting, document: documents.first, contentType: contentType, defaultFilename: documents.first?.fileName) { result in
                    switch result {
                    case .success(let selection):
                        completionHandler(Result.success([selection]))
                    case .failure(let error):
                        completionHandler(Result.failure(error))
                    }
                }
        } else {
            content
                .fileExporter(isPresented: $exporting, documents: documents, contentType: contentType) { result in
                    completionHandler(result)
                }
        }
#else
        content
            .sheet(isPresented: $exporting, onDismiss: {
                track("Share view dismiss")
            }, content: {
                ActivityView(documents: $documents)
                    .modifier(SheetModifier())
            })
#endif
    }
    
    func completionHandler(_ result: Result<[URL], any Error>) {
        switch result {
        case .success(let selection):
            track(selection)
            break
        case .failure(let error):
            track(error)
        }
    }
}
