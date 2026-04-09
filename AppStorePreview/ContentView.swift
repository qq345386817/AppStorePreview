//
//  ContentView.swift
//  AppStorePreview
//
//  Created by PK on 2025/8/11.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            PreviewImagesCreator()
                .tabItem {
                    Label("Get Preview Images", systemImage: "photo.artframe")
                }
                .tag("images")
            
            PreviewVideoCreator()
                .tabItem {
                    Label("Get Preview Video", systemImage: "video.square")
                }
                .tag("video")
            
            SettingsView()
                .tabItem {
                    Label("CLI Settings", systemImage: "terminal")
                }
                .tag("settings")
        }
    }
}
