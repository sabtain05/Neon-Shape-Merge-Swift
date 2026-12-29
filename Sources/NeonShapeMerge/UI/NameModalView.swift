import SwiftUI

struct NameModalView: View {
    @Binding var text: String
    let isEdit: Bool
    let onSave: (String) -> Void
    let onSecondary: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.78)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                Text("NEON NETWORK")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(GameConstants.neonCyan)
                    .tracking(0.8)

                Text("Enter your username for Global & Daily Leaderboards")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.68))
                    .multilineTextAlignment(.center)

                TextField("Type username...", text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white)
                    .padding(.vertical, 12)
