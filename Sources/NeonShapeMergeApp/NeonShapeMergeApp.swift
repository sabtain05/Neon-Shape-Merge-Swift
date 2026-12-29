import NeonShapeMerge
import SwiftUI

@main
struct NeonShapeMergeApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
                .preferredColorScheme(.dark)
        }
    }
}
