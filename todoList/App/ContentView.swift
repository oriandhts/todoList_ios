import SwiftUI
import SwiftData
import PhotosUI
import Charts
import CoreTransferable
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct ContentView: View {
    var body: some View {
        TabView {
            TodoHomeView()
                .tabItem {
                    Label("代办", systemImage: "checklist")
                }

            FitnessHomeView()
                .tabItem {
                    Label("健身", systemImage: "figure.run")
                }

            ProfileHomeView()
                .tabItem {
                    Label("我的", systemImage: "person")
                }
        }
        .tint(.teal)
    }

}

#Preview("主界面") {
    ContentView()
        .modelContainer(PreviewData.container)
}
