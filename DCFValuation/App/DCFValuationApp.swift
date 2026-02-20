import SwiftUI

@main
struct DCFValuationApp: App {
    @StateObject private var viewModel = DCFViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .preferredColorScheme(.dark)
        }
    }
}
