import SwiftUI

struct GameCanvasView: View {
    let engine: PhysicsEngine

    var body: some View {
        Canvas { context, size in
            let scaleX = size.width / GameConstants.boxWidth
            let scaleY = size.height / GameConstants.boxHeight
            let scale = min(scaleX, scaleY)
