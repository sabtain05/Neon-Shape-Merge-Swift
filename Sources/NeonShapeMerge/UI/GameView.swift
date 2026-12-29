import SwiftUI

public struct GameView: View {
    @StateObject private var controller = GameController()
    @State private var showNameModal = false
    @State private var nameModalIsEdit = false
    @State private var nameInput = ""

    public init() {}

    public var body: some View {
        ZStack {
            GameConstants.bgColor
                .ignoresSafeArea()

