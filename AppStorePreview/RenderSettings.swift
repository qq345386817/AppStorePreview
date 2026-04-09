//
//  RenderSettings.swift
//  AppStorePreview
//
//  Created by PK on 2024/6/8.
//

import Foundation
import AVFoundation

struct RenderSettings {
    
    /// 常见视频尺寸：720p 1280*720, 1080p 1920*1080, 480p 720*480
    var size : CGSize = .zero
    /// frames per second. Standard video rates 24, 25, 30, 60 fps etc.
    var fps: Int32 = 6
    var avCodecKey = AVVideoCodecType.h264
    var videoFilename = "AppStorePreview"
    var videoFilenameExt = "mp4"
    
    
    var outputURL: URL {
        // Use the CachesDirectory so the rendered video file sticks around as long as we need it to.
        // Using the CachesDirectory ensures the file won't be included in a backup of the app.
        String.tmpDirURL(videoFilename, ext: videoFilenameExt)
    }
}
