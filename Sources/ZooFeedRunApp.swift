import SwiftUI

@main
struct ZooFeedRunApp: App {
    @StateObject private var game = GameViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(game: game)
                .preferredColorScheme(.dark)
        }
    }
}
