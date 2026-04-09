//
//  PHPickerModifier.swift
//  AppStorePreview
//
//  Created by PK on 2024/6/26.
//

import SwiftUI
#if canImport(UIKit)
import SwiftUIPHPicker
#endif

struct PHPickerModifier: ViewModifier {
    @Binding var showSheet: Bool
    var tmpFileUrl: URL?
    var pickerHandler: ((Result<[URL], any Error>) -> Void)
    
    func body(content: Content) -> some View {
        content
#if os(macOS)
            .fileImporter(isPresented: $showSheet, allowedContentTypes: [.image], allowsMultipleSelection: true) { result in
                pickerHandler(result)
            }
#else
            .phPicker(isPresented: $showSheet) { result in
                didPick(result)
            }
            .phPickerMaxSelectionCount(1)
            .phPickerFilter(.all(of: [.images]))
            .phPickerVideoDestination { temporaryURL in
                guard let tmpFileUrl = tmpFileUrl else { return temporaryURL }
                // 根据 SwiftUIPHPicker 库 phPickerVideoDestination 方法的说明：从相册获取视频时，Apple 会把视频文件存储在一个临时路径，并迅速删除该文件。
                // 所以，需要指定一个空路径，把该临时文件保存起来。根据 SwiftUIPHPicker 库的代码，处理如下：
                // 这里不能用 newURL.absoluteString ，会判断错误
                if FileManager.default.fileExists(atPath: tmpFileUrl.path) {
                    do {
                        try FileManager.default.removeItem(at: tmpFileUrl)
                    } catch {
                        track(error)
                    }
                }
                return tmpFileUrl
            }
#endif
    }
    
#if canImport(UIKit)
    private func didPick(_ result: Result<[PHSelectedObject], any Error>) {
        switch result {
        case .success(let selection):
            // 当用户取消选择时，返回为空
            guard let selectResult = selection.first else {
                return
            }
            switch selectResult {
            case .video(let url):
                pickerHandler(.success([url]))
            default:
                fatalError("Pick type error.")
                break
            }
        case .failure(let error):
            track(error)
            pickerHandler(.failure(error))
        }
    }
#endif
}
