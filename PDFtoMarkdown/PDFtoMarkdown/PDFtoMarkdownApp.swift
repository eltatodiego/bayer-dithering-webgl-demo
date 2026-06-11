import SwiftUI

@main
struct PDFtoMarkdownApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 480, height: 360)
    }
}
