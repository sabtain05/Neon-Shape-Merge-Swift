import SwiftUI

public struct GameView: View {
    @StateObject private var controller = GameController()
    @State private var showNameModal = false
