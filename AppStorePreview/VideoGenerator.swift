//
//  VideoGenerator.swift
//  AppStorePreview
//
//  Created by PK on 2024/6/4.
//

import Foundation
import CoreImage
import AVFoundation
import SwiftUI

class VideoGenerator {
    static let defaultSize = CGSize(width: 720, height: 480)
    // settings.size 必须提前设置
    var settings = RenderSettings(size: VideoGenerator.defaultSize, avCodecKey: .h264)
    
    func getVideo(from images: [UIImage], completion: @escaping (ExportDocument) -> ()) async throws {
        if images.isEmpty {
            throw RuntimeError("No images to process.")
        }
        settings.fps = getFPS(images.count + 1)
        settings.size = images.first?.size ?? VideoGenerator.defaultSize
        let imageAnimator = ImageAnimator(renderSettings: settings)
        // 根据 Stack Overflow 原贴的说法，images.count == 1 时，程序会报错。可以这样处理：images = [image, image]
        var cgImgs: [CGImage] = []
        for img in images {
            if let cgImg = img.cgImage {
                cgImgs.append(cgImg)
            }
        }
        if cgImgs.count == 1 {
            cgImgs.append(cgImgs[0])
        }
        imageAnimator.images = cgImgs
        
        let outputURL = settings.outputURL
        // 这里需要在 异步线程 执行
        imageAnimator.render() {
            track("yes")
            let result = ExportDocument(documentUrl: outputURL, previewImage: images.first, fileName: "AppStorePreview.mp4")
            completion(result)
        }
        track(outputURL)
    }
    
    private func getFPS(_ imgCount: Int) -> Int32 {
        switch imgCount {
        case 0: return 6
        // 视频长度不宜过短，通过控制 fps，保证视频最短 1s
        case 1...6: return Int32(imgCount)
        case 7...24: return 6
        case 25...48: return 12
        default: return 24
        }
    }
}
